import 'dart:async';
import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter/services.dart';
import 'package:flutter_pecha/core/services/audio/microphone_in_use.dart';
import 'package:flutter_pecha/features/group_chat/data/datasource/speech_to_text_remote_datasource.dart';
import 'package:flutter_pecha/features/group_chat/presentation/utils/prayer_voice_recorder.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:permission_handler/permission_handler.dart';

/// The microphone permission, answered by the test.
class _FakePermission implements MicrophonePermission {
  _FakePermission(this.current, {PermissionStatus? onRequest})
    : onRequest = onRequest ?? current;

  PermissionStatus current;
  final PermissionStatus onRequest;
  Completer<PermissionStatus>? holdStatus;
  var requested = 0;

  @override
  Future<PermissionStatus> status() async =>
      holdStatus != null ? holdStatus!.future : current;

  @override
  Future<PermissionStatus> request() async {
    requested++;
    return current = onRequest;
  }
}

/// Answers only once the request is cancelled, as a slow worker would.
class _HangingAdapter implements HttpClientAdapter {
  var fetched = 0;

  /// Completes when the first request reaches the adapter. The upload reads
  /// the recording from disk first, so a fixed number of event-loop turns
  /// is not enough on a slow machine.
  final reached = Completer<void>();

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    fetched++;
    if (!reached.isCompleted) reached.complete();
    await cancelFuture;
    throw DioException.requestCancelled(
      requestOptions: options,
      reason: 'cancelled',
    );
  }

  @override
  void close({bool force = false}) {}
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const channel = MethodChannel('com.llfbandit.record/messages');
  const pathProvider = MethodChannel('plugins.flutter.io/path_provider');
  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;

  tearDown(() {
    messenger.setMockMethodCallHandler(channel, null);
    messenger.setMockMethodCallHandler(pathProvider, null);
    microphoneInUse.value = false;
  });

  SpeechToTextRemoteDatasource datasource([HttpClientAdapter? adapter]) {
    final dio = Dio();
    if (adapter != null) dio.httpClientAdapter = adapter;
    return SpeechToTextRemoteDatasource(
      dio: dio,
      baseUrl: 'https://stt.example.test',
    );
  }

  /// A microphone that is allowed and records to a real file.
  Future<Directory> fakeMicrophone({Completer<void>? holdStop}) async {
    final dir = await Directory.systemTemp.createTemp('prayer_voice_test');
    addTearDown(() async {
      if (await dir.exists()) await dir.delete(recursive: true);
    });
    messenger.setMockMethodCallHandler(pathProvider, (call) async {
      return dir.path;
    });
    String? path;
    messenger.setMockMethodCallHandler(channel, (call) async {
      final args = call.arguments;
      switch (call.method) {
        case 'create':
          // The recorder's state events, which the plugin listens to.
          final id = (args as Map)['recorderId'];
          messenger.setMockStreamHandler(
            EventChannel('com.llfbandit.record/events/$id'),
            MockStreamHandler.inline(onListen: (_, _) {}),
          );
          return null;
        case 'start':
          path = (args as Map)['path'] as String;
          await File(path!).writeAsBytes([0, 1, 2, 3]);
          return null;
        case 'stop':
          await holdStop?.future;
          return path;
        case 'isRecording':
          return true;
        case 'getAmplitude':
          return {'current': -160.0, 'max': -160.0};
        default:
          return null;
      }
    });
    return dir;
  }

  test(
    'a second tap while the first waits on permission starts nothing',
    () async {
      final permission = _FakePermission(
        PermissionStatus.denied,
        onRequest: PermissionStatus.denied,
      )..holdStatus = Completer<PermissionStatus>();
      final recorder = PrayerVoiceRecorder(
        datasource: datasource(),
        permission: permission,
      );
      addTearDown(recorder.dispose);

      final first = recorder.start();
      await pumpEventQueue();
      expect(recorder.isBusy, isTrue);

      expect(await recorder.start(), PrayerVoiceStart.failed);

      permission.holdStatus!.complete(PermissionStatus.denied);
      expect(await first, PrayerVoiceStart.denied);
      expect(permission.requested, 1);
      expect(recorder.isBusy, isFalse);
      expect(recorder.status, PrayerVoiceStatus.idle);
      expect(microphoneInUse.value, isFalse);
    },
  );

  test('the microphone counts as in use only while recording', () async {
    await fakeMicrophone();
    final recorder = PrayerVoiceRecorder(
      datasource: datasource(),
      permission: _FakePermission(PermissionStatus.granted),
    );
    addTearDown(recorder.dispose);

    expect(await recorder.start(), PrayerVoiceStart.started);
    expect(microphoneInUse.value, isTrue);

    await recorder.cancel();
    expect(microphoneInUse.value, isFalse);
  });

  test('a recording being sent stops when the screen closes', () async {
    await fakeMicrophone();
    final adapter = _HangingAdapter();
    final recorder = PrayerVoiceRecorder(
      datasource: datasource(adapter),
      permission: _FakePermission(PermissionStatus.granted),
    );

    expect(await recorder.start(), PrayerVoiceStart.started);
    final sent = recorder.finish(language: 'en');
    await adapter.reached.future.timeout(const Duration(seconds: 5));
    expect(adapter.fetched, 1);
    // The player behind may be heard again while the text is on its way.
    expect(microphoneInUse.value, isFalse);

    recorder.dispose();

    await expectLater(
      sent.timeout(const Duration(seconds: 5)),
      throwsA(isA<SpeechToTextException>()),
    );
  });

  test(
    'a recording is not sent when the screen closes while it stops',
    () async {
      final holdStop = Completer<void>();
      await fakeMicrophone(holdStop: holdStop);
      final adapter = _HangingAdapter();
      final recorder = PrayerVoiceRecorder(
        datasource: datasource(adapter),
        permission: _FakePermission(PermissionStatus.granted),
      );

      expect(await recorder.start(), PrayerVoiceStart.started);
      final sent = recorder.finish(language: 'en');
      await pumpEventQueue();

      recorder.dispose();
      holdStop.complete();

      await expectLater(
        sent.timeout(const Duration(seconds: 5)),
        throwsA(isA<SpeechToTextException>()),
      );
      expect(adapter.fetched, 0);
    },
  );

  test('a refusal the system will not ask again about is not asked', () async {
    final permission = _FakePermission(PermissionStatus.permanentlyDenied);
    final recorder = PrayerVoiceRecorder(
      datasource: datasource(),
      permission: permission,
    );
    addTearDown(recorder.dispose);

    expect(await recorder.start(), PrayerVoiceStart.blocked);
    expect(permission.requested, 0);
    expect(recorder.permissionDenied, isTrue);
    expect(microphoneInUse.value, isFalse);
  });

  test('a "no" in the system prompt is a refusal, not a block', () async {
    // Android after the first "Don't allow": it can still ask once more.
    final permission = _FakePermission(
      PermissionStatus.denied,
      onRequest: PermissionStatus.permanentlyDenied,
    );
    final recorder = PrayerVoiceRecorder(
      datasource: datasource(),
      permission: permission,
    );
    addTearDown(recorder.dispose);

    expect(await recorder.start(), PrayerVoiceStart.denied);
    expect(permission.requested, 1);
    expect(recorder.permissionDenied, isTrue);

    // The prompt won't show again: the next tap is a block.
    expect(await recorder.start(), PrayerVoiceStart.blocked);
    expect(permission.requested, 1);
  });

  test('the permission is read without asking', () async {
    final permission = _FakePermission(PermissionStatus.permanentlyDenied);
    final recorder = PrayerVoiceRecorder(
      datasource: datasource(),
      permission: permission,
    );
    addTearDown(recorder.dispose);

    await recorder.refreshPermission();
    expect(recorder.permissionDenied, isTrue);

    // Turned on in Settings, then back in the app.
    permission.current = PermissionStatus.granted;
    await recorder.refreshPermission();
    expect(recorder.permissionDenied, isFalse);
    expect(permission.requested, 0);
  });
}
