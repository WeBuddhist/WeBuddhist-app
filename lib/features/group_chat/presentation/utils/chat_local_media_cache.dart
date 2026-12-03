import 'dart:async';
import 'dart:io';

import 'package:flutter/widgets.dart';
import 'package:flutter_cache_manager/flutter_cache_manager.dart';
import 'package:flutter_pecha/core/cache/app_image_cache_manager.dart';
import 'package:flutter_pecha/core/cache/chat_video_cache_manager.dart';
import 'package:flutter_pecha/core/utils/network_image_utils.dart';
import 'package:flutter_pecha/features/group_chat/data/models/chat_message_media.dart';

/// What the device itself sent for one uploaded media item: the compressed
/// photo, or a video's poster frame and compressed clip.
@immutable
class ChatLocalMediaFiles {
  const ChatLocalMediaFiles({required this.image, this.video});

  /// The photo, or the video's poster.
  final File image;
  final File? video;
}

/// Decode width shared by the pending tiles and the local placeholder of a
/// sent tile, so the second paints from the [ImageCache] entry of the first.
const chatLocalTileDecodeWidth = 480;

ImageProvider chatLocalTileProvider(File file) =>
    ResizeImage(FileImage(file), width: chatLocalTileDecodeWidth);

/// Local files for media this device just sent, by media id. A sent bubble
/// paints from these while the server copy loads, so a send never flashes
/// back to a placeholder. Lives for the app session.
class ChatLocalMediaCache {
  ChatLocalMediaCache._();

  static final ChatLocalMediaCache instance = ChatLocalMediaCache._();

  static const _maxEntries = 200;

  /// How long an upload's own files outlive the hand-off to the disk cache,
  /// so a viewer already playing a just-sent clip from them isn't cut off.
  /// The longest chat video.
  static const tempFileGrace = Duration(minutes: 2);

  final _files = <String, ChatLocalMediaFiles>{};

  /// Entries whose files were written by an upload (compressed copies,
  /// posters) and so are this cache's to delete. The member's originals are
  /// never in here.
  final _temporary = <String, ChatLocalMediaFiles>{};

  ChatLocalMediaFiles? operator [](String mediaId) => _files[mediaId];

  void register(String mediaId, ChatLocalMediaFiles files) {
    if (mediaId.isEmpty) return;
    _files.remove(mediaId);
    _files[mediaId] = files;
    while (_files.length > _maxEntries) {
      _files.remove(_files.keys.first);
    }
  }

  @visibleForTesting
  void clear() {
    _files.clear();
    _temporary.clear();
  }

  /// Registers an upload's files, before the message carrying them is sent,
  /// so its bubble paints from them on its very first frame. They are the
  /// cache's from here on: [seedDiskCaches] or [discard] deletes them.
  void registerAll(Map<String, ChatLocalMediaFiles> localById) {
    localById.forEach((id, files) {
      if (id.isEmpty) return;
      register(id, files);
      _temporary[id] = files;
    });
  }

  /// For a message that was never sent: forgets its files and deletes them.
  Future<void> discard(Iterable<String> mediaIds) async {
    for (final id in mediaIds) {
      final temp = _temporary.remove(id);
      if (temp == null) continue;
      if (identical(_files[id], temp)) _files.remove(id);
      await _delete(temp);
    }
  }

  /// Copies the registered files of a sent message into the disk caches
  /// under its server URLs, so a reopened chat or a restarted app shows them
  /// without downloading. Each entry then points at the cached copy, and the
  /// upload's own files are deleted after [tempFileGrace], so nothing is
  /// stored twice. Fire and forget; never throws.
  void seedDiskCaches(List<ChatMessageMedia> media) {
    for (final item in media) {
      final local = _files[item.id];
      if (local == null) continue;
      unawaited(_seedDiskCaches(item, local));
    }
  }

  Future<void> _seedDiskCaches(
    ChatMessageMedia item,
    ChatLocalMediaFiles local,
  ) async {
    File? cachedImage;
    File? cachedVideo;
    try {
      final imageBytes = await local.image.readAsBytes();
      final isVideo = item.mediaType.toUpperCase() == 'VIDEO';
      final imageUrls = <String?>[item.thumbnailUrl, if (!isVideo) item.url];
      // Every URL is seeded, so the viewer's full image is cached as well as
      // the bubble's thumbnail; the first one cached is the file kept.
      for (final url in imageUrls) {
        final cached = await _put(
          appImageCacheManager,
          url,
          () => Stream.value(imageBytes),
          'jpg',
        );
        cachedImage ??= cached;
      }
      final video = local.video;
      if (isVideo && video != null) {
        cachedVideo = await _put(
          chatVideoCacheManager,
          item.url,
          // Streamed: a clip can be 40 MB, too much to hold in memory.
          video.openRead,
          'mp4',
        );
      }
    } catch (_) {
      // Seeding is an optimisation; the network copy still works.
    }

    final temp = _temporary.remove(item.id);
    if (temp == null) return;
    if (identical(_files[item.id], temp)) {
      if (cachedImage != null) {
        register(
          item.id,
          ChatLocalMediaFiles(image: cachedImage, video: cachedVideo),
        );
      } else {
        _files.remove(item.id);
      }
    }
    unawaited(Future<void>.delayed(tempFileGrace, () => _delete(temp)));
  }

  /// The cached file for [url], putting [source] there first if needed.
  Future<File?> _put(
    CacheManager manager,
    String? url,
    Stream<List<int>> Function() source,
    String extension,
  ) async {
    if (url == null || url.isEmpty) return null;
    final key = stableNetworkImageCacheKey(url);
    final existing = await manager.getFileFromCache(key);
    if (existing != null) return existing.file;
    return manager.putFileStream(
      url,
      source(),
      key: key,
      fileExtension: extension,
    );
  }

  Future<void> _delete(ChatLocalMediaFiles files) async {
    for (final file in [files.image, files.video]) {
      if (file == null) continue;
      try {
        if (await file.exists()) await file.delete();
      } catch (_) {}
    }
  }
}

/// Width over height of a local photo, as the tile will decode it (EXIF
/// rotation applied). Also warms the [ImageCache] for that tile. Null when
/// the file can't be decoded.
Future<double?> resolveLocalImageAspect(File file) {
  final completer = Completer<double?>();
  final stream = chatLocalTileProvider(file).resolve(ImageConfiguration.empty);
  late final ImageStreamListener listener;
  listener = ImageStreamListener(
    (info, _) {
      final w = info.image.width;
      final h = info.image.height;
      if (!completer.isCompleted) {
        completer.complete(w > 0 && h > 0 ? w / h : null);
      }
      stream.removeListener(listener);
    },
    onError: (_, _) {
      if (!completer.isCompleted) completer.complete(null);
      stream.removeListener(listener);
    },
  );
  stream.addListener(listener);
  return completer.future.timeout(
    const Duration(seconds: 2),
    onTimeout: () {
      // A decode that never ends must not keep the stream alive.
      stream.removeListener(listener);
      return null;
    },
  );
}
