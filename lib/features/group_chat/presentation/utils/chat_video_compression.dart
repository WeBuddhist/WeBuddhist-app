import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:video_compress/video_compress.dart';

/// Thrown by [ChatVideoCompression.compress] when another upload's video is
/// still compressing.
class ChatVideoCompressionBusy implements Exception {
  const ChatVideoCompressionBusy();
}

/// The one place the app compresses a chat video.
///
/// `video_compress` is a process-wide singleton: it runs one compression at
/// a time, throws on a second, reports progress on one shared stream, and
/// its cancel stops whatever is running. This gives each compression an
/// owner, so a caller only ever sees its own progress and can only cancel
/// its own run.
class ChatVideoCompression {
  ChatVideoCompression._();

  static Object? _owner;

  /// A video is compressing for some upload.
  static bool get isBusy => _owner != null || VideoCompress.isCompressing;

  /// Compresses [path] for [owner]. Throws [ChatVideoCompressionBusy] when
  /// another owner's video is compressing.
  static Future<MediaInfo?> compress(
    Object owner,
    String path, {
    void Function(double fraction)? onProgress,
  }) async {
    if (isBusy) throw const ChatVideoCompressionBusy();
    _owner = owner;
    final progress = VideoCompress.compressProgress$.subscribe((percent) {
      if (identical(_owner, owner)) onProgress?.call(percent / 100);
    });
    try {
      return await VideoCompress.compressVideo(
        path,
        quality: VideoQuality.DefaultQuality,
        deleteOrigin: false,
        includeAudio: true,
      );
    } catch (_) {
      // The plugin only clears its busy flag on a normal return, so a
      // native error would block every later video until a restart.
      // ignore: invalid_use_of_protected_member
      VideoCompress.setProcessingStatus(false);
      rethrow;
    } finally {
      progress.unsubscribe();
      if (identical(_owner, owner)) _owner = null;
    }
  }

  /// Stops the compression running for [owner]; another owner's run is left
  /// alone.
  static void cancel(Object owner) {
    if (!identical(_owner, owner)) return;
    unawaited(VideoCompress.cancelCompression());
  }

  @visibleForTesting
  static void resetForTest() => _owner = null;
}
