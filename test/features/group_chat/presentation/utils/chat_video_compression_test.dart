import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_pecha/features/group_chat/presentation/utils/chat_video_compression.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:video_compress/video_compress.dart';

const _channel = MethodChannel('video_compress');

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late List<String> calls;
  late Completer<String?> compressing;
  late Object? compressError;

  setUp(() {
    calls = [];
    compressing = Completer<String?>();
    compressError = null;
    ChatVideoCompression.resetForTest();
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(_channel, (call) async {
          calls.add(call.method);
          if (call.method == 'compressVideo') {
            final error = compressError;
            if (error != null) throw error;
            return compressing.future;
          }
          return null;
        });
  });

  tearDown(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(_channel, null);
    // ignore: invalid_use_of_protected_member
    VideoCompress.setProcessingStatus(false);
    ChatVideoCompression.resetForTest();
  });

  test('a second upload is told the compressor is busy', () async {
    final first = Object();
    final running = ChatVideoCompression.compress(first, '/a.mp4');
    expect(ChatVideoCompression.isBusy, isTrue);

    await expectLater(
      ChatVideoCompression.compress(Object(), '/b.mp4'),
      throwsA(isA<ChatVideoCompressionBusy>()),
    );

    compressing.complete(null);
    await running;
    expect(ChatVideoCompression.isBusy, isFalse);
  });

  test('cancel stops only the caller\'s own compression', () async {
    final owner = Object();
    final running = ChatVideoCompression.compress(owner, '/a.mp4');

    ChatVideoCompression.cancel(Object());
    await Future<void>.delayed(Duration.zero);
    expect(calls, isNot(contains('cancelCompression')));

    ChatVideoCompression.cancel(owner);
    await Future<void>.delayed(Duration.zero);
    expect(calls, contains('cancelCompression'));

    compressing.complete(null);
    await running;
  });

  test('a native failure frees the compressor for the next video', () async {
    compressError = PlatformException(code: 'boom');

    // The plugin logs the error and returns no file.
    expect(await ChatVideoCompression.compress(Object(), '/a.mp4'), isNull);

    expect(ChatVideoCompression.isBusy, isFalse);
    expect(VideoCompress.isCompressing, isFalse);
  });
}
