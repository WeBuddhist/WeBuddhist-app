import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter/services.dart';
import 'package:flutter_pecha/features/group_chat/data/datasource/speech_to_text_remote_datasource.dart';
import 'package:flutter_pecha/features/group_chat/presentation/utils/prayer_voice_recorder.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const channel = MethodChannel('com.llfbandit.record/messages');
  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;

  tearDown(() => messenger.setMockMethodCallHandler(channel, null));

  test(
    'a second tap while the first waits on permission starts nothing',
    () async {
      final permission = Completer<bool>();
      var asked = 0;
      messenger.setMockMethodCallHandler(channel, (call) async {
        if (call.method == 'hasPermission') {
          asked++;
          return permission.future;
        }
        return null;
      });
      final recorder = PrayerVoiceRecorder(
        datasource: SpeechToTextRemoteDatasource(
          dio: Dio(),
          baseUrl: 'https://stt.example.test',
        ),
      );
      addTearDown(recorder.dispose);

      final first = recorder.start();
      await pumpEventQueue();
      expect(recorder.isBusy, isTrue);

      expect(await recorder.start(), PrayerVoiceStart.failed);

      permission.complete(false);
      expect(await first, PrayerVoiceStart.denied);
      expect(asked, 1);
      expect(recorder.isBusy, isFalse);
      expect(recorder.status, PrayerVoiceStatus.idle);
    },
  );
}
