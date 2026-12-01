import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter_image_compress/flutter_image_compress.dart';

/// Pixel size of an encoded image, read from its header without decoding
/// the pixels. Null when the format can't be read (HEIC on some Android
/// versions, say).
Future<({int width, int height})?> readChatImageSize(File file) async {
  ui.ImmutableBuffer? buffer;
  ui.ImageDescriptor? descriptor;
  try {
    buffer = await ui.ImmutableBuffer.fromFilePath(file.path);
    descriptor = await ui.ImageDescriptor.encoded(buffer);
    return (width: descriptor.width, height: descriptor.height);
  } catch (_) {
    return null;
  } finally {
    descriptor?.dispose();
    buffer?.dispose();
  }
}

/// JPEG steps tried until the file fits, starting near the API's ≈ 0.8.
const _qualities = [80, 70, 60, 50];

/// Re-encodes [source] as a JPEG at [destPath] with its longest edge at
/// most [maxEdge] and its size at most [maxBytes]. EXIF is stripped and
/// the picture turned upright; HEIC and PNG come out as JPEG.
///
/// Returns the file and its final size, or null when it can't be read or
/// stays over [maxBytes] at the lowest quality.
Future<({File file, int width, int height})?> compressChatImage(
  File source,
  String destPath, {
  required int maxEdge,
  required int maxBytes,
}) async {
  // flutter_image_compress scales the picture until its *shorter* edge
  // meets the target (`min(w / minWidth, h / minHeight)`), so the target
  // is worked out from the shape: the shorter edge the longest edge of
  // [maxEdge] implies. Never upscales.
  var target = await _shortEdgeTarget(source, maxEdge);

  for (final quality in _qualities) {
    // Two passes at most: when the source's size couldn't be read, the
    // first pass shows the shape and the second hits the edge exactly.
    for (var pass = 0; pass < 2; pass++) {
      final out = await FlutterImageCompress.compressAndGetFile(
        source.path,
        destPath,
        quality: quality,
        minWidth: target,
        minHeight: target,
        format: CompressFormat.jpeg,
        keepExif: false,
        autoCorrectionAngle: true,
      );
      if (out == null) return null;
      final file = File(out.path);
      final size = await readChatImageSize(file);
      if (size == null) return null;
      final longest = math.max(size.width, size.height);
      if (longest > maxEdge) {
        final shortest = math.min(size.width, size.height);
        target = math.max(1, (shortest * maxEdge / longest).floor());
        continue;
      }
      if (await file.length() <= maxBytes) {
        return (file: file, width: size.width, height: size.height);
      }
      break;
    }
  }
  final leftover = File(destPath);
  if (await leftover.exists()) await leftover.delete();
  return null;
}

Future<int> _shortEdgeTarget(File source, int maxEdge) async {
  final size = await readChatImageSize(source);
  if (size == null) return maxEdge;
  final longest = math.max(size.width, size.height);
  final shortest = math.min(size.width, size.height);
  if (longest <= maxEdge) return shortest;
  return math.max(1, (shortest * maxEdge / longest).floor());
}
