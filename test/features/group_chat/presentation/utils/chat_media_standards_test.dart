import 'dart:convert';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_pecha/core/error/failures.dart';
import 'package:flutter_pecha/features/group_chat/domain/repositories/group_chat_repository.dart';
import 'package:flutter_pecha/features/group_chat/presentation/utils/chat_media_errors.dart';
import 'package:flutter_pecha/features/group_chat/presentation/utils/chat_media_limits.dart';
import 'package:flutter_pecha/features/group_chat/presentation/utils/chat_media_uploader.dart';
import 'package:flutter_pecha/features/group_chat/presentation/utils/chat_video_compression.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:video_compress/video_compress.dart';

/// Fails the test if anything is uploaded.
class _NoUploadRepository extends Fake implements GroupChatRepository {}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('chatMediaUploadErrorFor', () {
    test('reads the API codes the interceptor keeps', () {
      expect(
        chatMediaUploadErrorFor(
          const ValidationFailure('x', code: 'VIDEO_TOO_LONG'),
        ),
        ChatMediaUploadError.videoTooLong,
      );
      expect(
        chatMediaUploadErrorFor(
          const ValidationFailure('x', code: 'UNSUPPORTED_MEDIA_TYPE'),
        ),
        ChatMediaUploadError.unsupported,
      );
    });

    test('sorts statuses that arrive without a code', () {
      expect(
        chatMediaUploadErrorFor(const AuthorizationFailure('Forbidden')),
        ChatMediaUploadError.disabled,
      );
      expect(
        chatMediaUploadErrorFor(const RateLimitFailure('Too many requests')),
        ChatMediaUploadError.rateLimited,
      );
      expect(
        chatMediaUploadErrorFor(
          const ServerFailure('HTTP 413: CHAT_MEDIA_TOO_LARGE'),
        ),
        ChatMediaUploadError.tooLarge,
      );
      expect(
        chatMediaUploadErrorFor(const NetworkFailure('offline')),
        ChatMediaUploadError.failed,
      );
    });
  });

  group('limits', () {
    test('a video is only judged on length before it is compressed', () {
      expect(validateChatVideo(duration: const Duration(seconds: 120)), isNull);
      expect(
        validateChatVideo(duration: const Duration(seconds: 121)),
        isA<ChatVideoTooLong>(),
      );
    });

    test('a size just over the limit never reads as the limit', () {
      expect(
        ChatVideoTooLarge(kChatMaxVideoBytes + 30 * 1024).megabytes,
        '40.1',
      );
      expect(ChatVideoTooLarge(52 * 1024 * 1024).megabytes, '52');
    });
  });

  group('video upload', () {
    const channel = MethodChannel('video_compress');
    late Directory dir;

    setUp(() {
      dir = Directory.systemTemp.createTempSync('chat_media_standards');
      ChatVideoCompression.resetForTest();
    });

    tearDown(() {
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, null);
      // ignore: invalid_use_of_protected_member
      VideoCompress.setProcessingStatus(false);
      if (dir.existsSync()) dir.deleteSync(recursive: true);
    });

    test(
      'a clip still over 40 MB once compressed is refused, not sent',
      () async {
        // Sparse, so the test writes almost nothing to disk.
        final compressed = File('${dir.path}/out.mp4');
        final raf = compressed.openSync(mode: FileMode.write);
        raf.setPositionSync(kChatMaxVideoBytes + 1024 * 1024);
        raf.writeByteSync(0);
        raf.closeSync();

        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
            .setMockMethodCallHandler(channel, (call) async {
              if (call.method == 'compressVideo') {
                return jsonEncode({'path': compressed.path, 'isCancel': false});
              }
              return null;
            });

        final uploader = ChatMediaUploader(
          repository: _NoUploadRepository(),
          onProgress: (_, _) {},
        );
        final result = await uploader.compressAndUpload(
          files: [File('${dir.path}/original.mov')],
          mediaType: 'VIDEO',
        );

        expect(result.error, ChatMediaUploadError.videoTooLarge);
        expect(result.videoBytes, greaterThan(kChatMaxVideoBytes));
        expect(result.mediaIds, isEmpty);
        // The compressed copy was the upload's own: it is cleaned up.
        expect(compressed.existsSync(), isFalse);
      },
    );
  });
}
