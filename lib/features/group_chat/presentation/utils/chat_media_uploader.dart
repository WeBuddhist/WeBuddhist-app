import 'dart:async';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_image_compress/flutter_image_compress.dart';
import 'package:video_compress/video_compress.dart';
import 'package:path_provider/path_provider.dart';
import 'package:flutter_pecha/core/error/failures.dart';
import 'package:flutter_pecha/features/group_chat/data/models/chat_message_media.dart';
import 'package:fpdart/fpdart.dart';
import 'package:flutter_pecha/features/group_chat/domain/repositories/group_chat_repository.dart';
import 'package:flutter_pecha/features/group_chat/presentation/utils/chat_local_media_cache.dart';
import 'package:flutter_pecha/features/group_chat/presentation/utils/chat_media_cleanup.dart';
import 'package:flutter_pecha/features/group_chat/presentation/utils/chat_video_compression.dart';

class ChatMediaUploadResult {
  final List<String> mediaIds;
  final bool isCancelled;
  final bool failed;

  /// Another upload's video was still compressing, so this one never
  /// started. Also [failed], so the message keeps its Retry.
  final bool videoBusy;

  /// The compressed files sent for each id in [mediaIds], so the sent
  /// message can paint from them instead of downloading its own media.
  final Map<String, ChatLocalMediaFiles> localFiles;

  ChatMediaUploadResult({
    required this.mediaIds,
    this.isCancelled = false,
    this.failed = false,
    this.videoBusy = false,
    this.localFiles = const {},
  });
}

class ChatMediaUploader {
  ChatMediaUploader({
    required GroupChatRepository repository,
    required void Function(int current, int total) onProgress,
    void Function(double fraction)? onFraction,
  })  : _repository = repository,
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
    // Their files now belong to the caller, through `localFiles`.
    _createdFiles.clear();
    return result;
  }

  /// Keeps the id of a finished upload before anything else, so a cancel that
  /// landed while the request was in flight still deletes it.
  ChatMessageMedia? _keep(Either<Failure, ChatMessageMedia> result) {
    final media = result.fold((_) => null, (m) => m);
    if (media != null) _uploadedMediaIds.add(media.id);
    return media;
  }

  void cancel() {
    if (_handedOff) return;
    _isCancelled = true;
    ChatVideoCompression.cancel(this);
    unawaited(_cleanupPendingUploads());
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
      if (mediaType == 'VIDEO') {
        if (_isCancelled) {
          return ChatMediaUploadResult(mediaIds: [], isCancelled: true);
        }

        final videoFile = files.first;

        final MediaInfo? mediaInfo;
        try {
          mediaInfo = await ChatVideoCompression.compress(
            this,
            videoFile.path,
            onProgress: (f) => _report(f * _videoCompressShare),
          );
        } on ChatVideoCompressionBusy {
          return ChatMediaUploadResult(
            mediaIds: [],
            failed: true,
            videoBusy: true,
          );
        }
        final compressedOut = mediaInfo?.file;
        if (compressedOut != null) _created(compressedOut, files);
        _report(_videoCompressShare);

        if (_isCancelled || mediaInfo == null || mediaInfo.file == null) {
          await _cleanupPendingUploads();
          return ChatMediaUploadResult(
            mediaIds: [],
            isCancelled: _isCancelled,
            failed: !_isCancelled,
          );
        }

        final compressedVideoFile = mediaInfo.file!;

        final File thumbnailFile = await VideoCompress.getFileThumbnail(
          videoFile.path,
          quality: 85,
        );
        _created(thumbnailFile, files);

        if (_isCancelled) {
          await _cleanupPendingUploads();
          return ChatMediaUploadResult(mediaIds: [], isCancelled: true);
        }

        int? width;
        int? height;
        try {
          final image =
              await decodeImageFromList(await thumbnailFile.readAsBytes());
          width = image.width;
          height = image.height;
          image.dispose();
        } catch (_) {}

        final result = await _repository.uploadChatMedia(
          fileBytes: await compressedVideoFile.readAsBytes(),
          filename: 'video_${DateTime.now().millisecondsSinceEpoch}.mp4',
          mediaType: 'VIDEO',
          quality: 'STANDARD',
          posterBytes: await thumbnailFile.readAsBytes(),
          posterFilename:
              'poster_${DateTime.now().millisecondsSinceEpoch}.jpg',
          width: width,
          height: height,
          onSendProgress: (sent, total) {
            if (total <= 0) return;
            _report(
              _videoCompressShare + (1 - _videoCompressShare) * sent / total,
            );
          },
        );

        final media = _keep(result);
        if (_isCancelled) {
          await _cleanupPendingUploads();
          return ChatMediaUploadResult(mediaIds: [], isCancelled: true);
        }
        if (media == null) {
          return ChatMediaUploadResult(mediaIds: [], failed: true);
        }
        _localFiles[media.id] = ChatLocalMediaFiles(
          image: thumbnailFile,
          video: compressedVideoFile,
        );
        _report(1);
        _onProgress(1, 1);
        return _success();
      }

      final tmpDir = await getTemporaryDirectory();

      for (var i = 0; i < totalCount; i++) {
        if (_isCancelled) {
          await _cleanupPendingUploads();
          return ChatMediaUploadResult(mediaIds: [], isCancelled: true);
        }

        final photoFile = files[i];
        final destPath =
            '${tmpDir.path}/chat_photo_${DateTime.now().millisecondsSinceEpoch}_$i.jpg';

        final XFile? compressedXFile =
            await FlutterImageCompress.compressAndGetFile(
          photoFile.path,
          destPath,
          quality: 85,
          autoCorrectionAngle: true,
        );

        if (compressedXFile != null) _created(File(compressedXFile.path), files);
        if (_isCancelled || compressedXFile == null) {
          await _cleanupPendingUploads();
          return ChatMediaUploadResult(
            mediaIds: [],
            isCancelled: _isCancelled,
            failed: !_isCancelled && compressedXFile == null,
          );
        }

        final compressedFile = File(compressedXFile.path);
        _report((i + _photoCompressShare) / totalCount);

        int? width;
        int? height;
        try {
          final image =
              await decodeImageFromList(await compressedFile.readAsBytes());
          width = image.width;
          height = image.height;
          image.dispose();
        } catch (_) {}

        final result = await _repository.uploadChatMedia(
          fileBytes: await compressedFile.readAsBytes(),
          filename: 'photo_${DateTime.now().millisecondsSinceEpoch}_$i.jpg',
          mediaType: 'IMAGE',
          quality: 'STANDARD',
          width: width,
          height: height,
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
        if (_isCancelled) {
          await _cleanupPendingUploads();
          return ChatMediaUploadResult(mediaIds: [], isCancelled: true);
        }
        if (media == null) {
          await _cleanupPendingUploads();
          return ChatMediaUploadResult(mediaIds: [], failed: true);
        }
        _localFiles[media.id] = ChatLocalMediaFiles(image: compressedFile);
        _report((i + 1) / totalCount);
        _onProgress(i + 1, totalCount);
      }

      return _success();
    } catch (_) {
      await _cleanupPendingUploads();
      return ChatMediaUploadResult(mediaIds: [], failed: true);
    }
  }
}