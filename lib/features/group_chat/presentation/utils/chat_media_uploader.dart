import 'dart:async';
import 'dart:io';

import 'package:flutter_pecha/core/error/failures.dart';
import 'package:flutter_pecha/features/group_chat/data/models/chat_message_media.dart';
import 'package:flutter_pecha/features/group_chat/domain/chat_upload_cancellation.dart';
import 'package:flutter_pecha/features/group_chat/domain/repositories/group_chat_repository.dart';
import 'package:flutter_pecha/features/group_chat/presentation/utils/chat_image_compress.dart';
import 'package:flutter_pecha/features/group_chat/presentation/utils/chat_local_media_cache.dart';
import 'package:flutter_pecha/features/group_chat/presentation/utils/chat_media_cleanup.dart';
import 'package:flutter_pecha/features/group_chat/presentation/utils/chat_media_errors.dart';
import 'package:flutter_pecha/features/group_chat/presentation/utils/chat_media_limits.dart';
import 'package:flutter_pecha/features/group_chat/presentation/utils/chat_video_compression.dart';
import 'package:fpdart/fpdart.dart';
import 'package:path_provider/path_provider.dart';
import 'package:video_compress/video_compress.dart';

class ChatMediaUploadResult {
  final List<String> mediaIds;
  final bool isCancelled;

  /// Why the upload failed; null when it succeeded or was cancelled.
  final ChatMediaUploadError? error;

  /// The compressed clip's size, for [ChatMediaUploadError.videoTooLarge].
  final int? videoBytes;

  /// The compressed files sent for each id in [mediaIds], so the sent
  /// message can paint from them instead of downloading its own media.
  final Map<String, ChatLocalMediaFiles> localFiles;

  bool get failed => error != null;

  ChatMediaUploadResult({
    required this.mediaIds,
    this.isCancelled = false,
    this.error,
    this.videoBytes,
    this.localFiles = const {},
  });

  ChatMediaUploadResult.cancelled()
    : this(mediaIds: const [], isCancelled: true);

  ChatMediaUploadResult.failed(ChatMediaUploadError error, {int? videoBytes})
    : this(mediaIds: const [], error: error, videoBytes: videoBytes);
}

class ChatMediaUploader {
  ChatMediaUploader({
    required GroupChatRepository repository,
    required void Function(int current, int total) onProgress,
    void Function(double fraction)? onFraction,
  }) : _repository = repository,
       _onProgress = onProgress,
       _onFraction = onFraction;

  final GroupChatRepository _repository;
  final void Function(int current, int total) _onProgress;

  /// Overall progress, 0 to 1, for the ring on the pending bubble. Never goes
  /// backwards, so the ring only ever fills.
  final void Function(double fraction)? _onFraction;
  double _fraction = 0;

  void _report(double fraction) {
    final next = fraction.clamp(0.0, 1.0);
    if (next <= _fraction) return;
    _fraction = next;
    _onFraction?.call(next);
  }

  /// Share of a video's progress taken by compressing it on the device.
  static const _videoCompressShare = 0.4;

  /// Share of each photo's slice taken by compressing it.
  static const _photoCompressShare = 0.15;

  bool _isCancelled = false;
  final List<String> _uploadedMediaIds = [];
  final Map<String, ChatLocalMediaFiles> _localFiles = {};

  /// Set once the ids are handed to the caller: from then on they belong to
  /// the message being sent, and [cancel] must not delete them.
  bool _handedOff = false;

  ChatMediaUploadResult _success() {
    final result = ChatMediaUploadResult(
      mediaIds: List.unmodifiable(_uploadedMediaIds),
      localFiles: Map.unmodifiable(_localFiles),
    );
    _handedOff = true;
    _uploadedMediaIds.clear();
    // The files in `localFiles` now belong to the caller; the rest (a
    // video's full-size frame, say) are done with.
    final kept = {
      for (final local in _localFiles.values) ...[
        local.image.path,
        if (local.video != null) local.video!.path,
      ],
    };
    _createdFiles.removeWhere((f) => kept.contains(f.path));
    unawaited(_deleteCreatedFiles());
    return result;
  }

  /// Keeps the id of a finished upload before anything else, so a cancel that
  /// landed while the request was in flight still deletes it.
  ChatMessageMedia? _keep(Either<Failure, ChatMessageMedia> result) {
    final media = result.fold((_) => null, (m) => m);
    if (media != null) _uploadedMediaIds.add(media.id);
    return media;
  }

  /// Stops the request that is sending, so a cancelled clip stops using
  /// data at once.
  final _cancellation = ChatUploadCancellation();

  void cancel() {
    if (_handedOff) return;
    _isCancelled = true;
    _cancellation.cancel();
    ChatVideoCompression.cancel(this);
    unawaited(_cleanupPendingUploads());
  }

  /// A cancel, or a failure sorted by the API's error.
  Future<ChatMediaUploadResult> _stop([Failure? failure]) async {
    await _cleanupPendingUploads();
    if (_isCancelled) return ChatMediaUploadResult.cancelled();
    return ChatMediaUploadResult.failed(
      failure == null
          ? ChatMediaUploadError.failed
          : chatMediaUploadErrorFor(failure),
    );
  }

  Future<void> _cleanupPendingUploads() async {
    final ids = List<String>.from(_uploadedMediaIds);
    _uploadedMediaIds.clear();
    await deletePendingChatMedia(_repository, ids);
  }

  /// Files this upload wrote (compressed copies, video posters). The
  /// member's own files are never in here.
  final List<File> _createdFiles = [];

  void _created(File file, List<File> originals) {
    if (originals.any((o) => o.path == file.path)) return;
    _createdFiles.add(file);
  }

  /// Deletes what this upload wrote, for an upload that will never be sent.
  Future<void> _deleteCreatedFiles() async {
    final files = List<File>.of(_createdFiles);
    _createdFiles.clear();
    for (final file in files) {
      try {
        if (await file.exists()) await file.delete();
      } catch (_) {}
    }
  }

  /// Compresses and uploads [files]. On success the compressed copies are
  /// handed over in [ChatMediaUploadResult.localFiles] (see
  /// [ChatLocalMediaCache], which deletes them once the message is sent or
  /// dropped); on cancel or failure they are deleted here.
  Future<ChatMediaUploadResult> compressAndUpload({
    required List<File> files,
    required String mediaType,
  }) async {
    final result = await _compressAndUpload(files: files, mediaType: mediaType);
    if (result.mediaIds.isEmpty) await _deleteCreatedFiles();
    return result;
  }

  Future<ChatMediaUploadResult> _compressAndUpload({
    required List<File> files,
    required String mediaType,
  }) async {
    final totalCount = files.length;
    _onProgress(0, totalCount);

    try {
      if (mediaType == 'VIDEO') return await _uploadVideo(files);

      final tmpDir = await getTemporaryDirectory();
      for (var i = 0; i < totalCount; i++) {
        if (_isCancelled) return _stop();

        final stamp = DateTime.now().microsecondsSinceEpoch;
        final compressed = await compressChatImage(
          files[i],
          '${tmpDir.path}/chat_photo_${stamp}_$i.jpg',
          maxEdge: kChatPhotoMaxEdge,
          maxBytes: kChatMaxPhotoBytes,
        );
        if (compressed != null) _created(compressed.file, files);
        if (_isCancelled) return _stop();
        if (compressed == null) {
          await _cleanupPendingUploads();
          return ChatMediaUploadResult.failed(
            await files[i].exists()
                ? ChatMediaUploadError.photoTooLarge
                : ChatMediaUploadError.unsupported,
          );
        }
        _report((i + _photoCompressShare) / totalCount);

        final result = await _repository.uploadChatMedia(
          filePath: compressed.file.path,
          filename: 'photo_${stamp}_$i.jpg',
          mediaType: 'IMAGE',
          quality: 'STANDARD',
          width: compressed.width,
          height: compressed.height,
          cancellation: _cancellation,
          onSendProgress: (sent, total) {
            if (total <= 0) return;
            _report(
              (i +
                      _photoCompressShare +
                      (1 - _photoCompressShare) * sent / total) /
                  totalCount,
            );
          },
        );

        final media = _keep(result);
        if (_isCancelled || media == null) {
          return _stop(result.fold((f) => f, (_) => null));
        }
        _localFiles[media.id] = ChatLocalMediaFiles(image: compressed.file);
        _report((i + 1) / totalCount);
        _onProgress(i + 1, totalCount);
      }

      return _success();
    } catch (_) {
      return _stop();
    }
  }

  /// One clip: compressed to 720p H.264/AAC MP4, checked against
  /// [kChatMaxVideoBytes] as sent, with a 640 px JPEG poster.
  Future<ChatMediaUploadResult> _uploadVideo(List<File> files) async {
    if (_isCancelled) return ChatMediaUploadResult.cancelled();
    final videoFile = files.first;

    final MediaInfo? mediaInfo;
    try {
      mediaInfo = await ChatVideoCompression.compress(
        this,
        videoFile.path,
        onProgress: (f) => _report(f * _videoCompressShare),
      );
    } on ChatVideoCompressionBusy {
      return ChatMediaUploadResult.failed(ChatMediaUploadError.videoBusy);
    }
    final compressedVideo = mediaInfo?.file;
    if (compressedVideo != null) _created(compressedVideo, files);
    _report(_videoCompressShare);
    if (_isCancelled) return _stop();
    if (compressedVideo == null) {
      return ChatMediaUploadResult.failed(ChatMediaUploadError.unsupported);
    }

    final videoBytes = await compressedVideo.length();
    if (videoBytes > kChatMaxVideoBytes) {
      return ChatMediaUploadResult.failed(
        ChatMediaUploadError.videoTooLarge,
        videoBytes: videoBytes,
      );
    }

    final frame = await VideoCompress.getFileThumbnail(
      videoFile.path,
      quality: 90,
    );
    _created(frame, files);
    final stamp = DateTime.now().microsecondsSinceEpoch;
    final poster = await compressChatImage(
      frame,
      '${frame.parent.path}/chat_poster_$stamp.jpg',
      maxEdge: kChatPosterMaxEdge,
      maxBytes: kChatMaxPosterBytes,
    );
    if (poster != null) _created(poster.file, files);
    if (_isCancelled) return _stop();
    if (poster == null) {
      return ChatMediaUploadResult.failed(ChatMediaUploadError.unsupported);
    }

    final result = await _repository.uploadChatMedia(
      filePath: compressedVideo.path,
      filename: 'video_$stamp.mp4',
      mediaType: 'VIDEO',
      quality: 'STANDARD',
      posterPath: poster.file.path,
      posterFilename: 'poster_$stamp.jpg',
      // The poster has the clip's shape, which is all the bubble needs.
      width: poster.width,
      height: poster.height,
      cancellation: _cancellation,
      onSendProgress: (sent, total) {
        if (total <= 0) return;
        _report(_videoCompressShare + (1 - _videoCompressShare) * sent / total);
      },
    );

    final media = _keep(result);
    if (_isCancelled || media == null) {
      return _stop(result.fold((f) => f, (_) => null));
    }
    _localFiles[media.id] = ChatLocalMediaFiles(
      image: poster.file,
      video: compressedVideo,
    );
    _report(1);
    _onProgress(1, 1);
    return _success();
  }
}
