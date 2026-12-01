import 'package:flutter/widgets.dart';
import 'package:flutter_pecha/core/error/failures.dart';
import 'package:flutter_pecha/core/extensions/context_ext.dart';
import 'package:flutter_pecha/features/group_chat/presentation/chat_send_error.dart';
import 'package:flutter_pecha/features/group_chat/presentation/utils/chat_media_limits.dart';

/// Why a photo or video message never reached the server.
enum ChatMediaUploadError {
  /// Another upload's video was still compressing.
  videoBusy,

  /// The compressed clip is still over [kChatMaxVideoBytes].
  videoTooLarge,

  /// A photo stays over [kChatMaxPhotoBytes] at the lowest quality.
  photoTooLarge,

  /// `MEDIA_TOO_LARGE` (413).
  tooLarge,

  /// `VIDEO_TOO_LONG`.
  videoTooLong,

  /// `UNSUPPORTED_MEDIA_TYPE`, `EMPTY_MEDIA_FILE`, or a file the device
  /// couldn't compress.
  unsupported,

  /// `MEDIA_UPLOAD_RATE_LIMITED`, `MEDIA_UPLOAD_TOO_MANY` (429).
  rateLimited,

  /// `CHAT_MEDIA_DISABLED`, `CHAT_MEDIA_NOT_ALLOWED_IN_ROOM` (403): media
  /// is switched off, so the attach button goes away.
  disabled,

  /// Anything else, network included: worth a retry.
  failed,
}

/// Sorts a failed `POST /chat/media` by the error the API sent.
///
/// The error interceptor keeps a `detail` code only for 400 and 409; a 403
/// or 429 arrives as its own failure type, and a 413 as a [ServerFailure]
/// whose message names the status. Those are enough here: on this endpoint
/// a 403 can only mean media is off and a 413 that the file is too large.
ChatMediaUploadError chatMediaUploadErrorFor(Failure failure) {
  final code = chatSendErrorCode(failure);
  switch (code) {
    case 'VIDEO_TOO_LONG':
      return ChatMediaUploadError.videoTooLong;
    case 'UNSUPPORTED_MEDIA_TYPE' || 'EMPTY_MEDIA_FILE':
      return ChatMediaUploadError.unsupported;
    case 'MEDIA_TOO_LARGE' || 'CHAT_MEDIA_TOO_LARGE':
      return ChatMediaUploadError.tooLarge;
    case 'CHAT_MEDIA_DISABLED' || 'CHAT_MEDIA_NOT_ALLOWED_IN_ROOM':
      return ChatMediaUploadError.disabled;
  }
  return switch (failure) {
    AuthorizationFailure() => ChatMediaUploadError.disabled,
    RateLimitFailure() => ChatMediaUploadError.rateLimited,
    ServerFailure(:final message)
        when message.contains('413') || message.contains('TOO_LARGE') =>
      ChatMediaUploadError.tooLarge,
    _ => ChatMediaUploadError.failed,
  };
}

/// The snackbar line for [error]. [videoBytes] is the compressed clip's
/// size, for [ChatMediaUploadError.videoTooLarge].
String chatMediaUploadErrorMessage(
  BuildContext context,
  ChatMediaUploadError error, {
  int? videoBytes,
}) {
  final l10n = context.l10n;
  return switch (error) {
    ChatMediaUploadError.videoBusy => l10n.group_chat_media_video_busy,
    ChatMediaUploadError.videoTooLarge =>
      videoBytes == null
          ? l10n.group_chat_media_error_too_large
          : l10n.group_chat_media_video_too_large(
            ChatVideoTooLarge(videoBytes).megabytes,
            kChatMaxVideoMb,
          ),
    ChatMediaUploadError.photoTooLarge =>
      l10n.group_chat_media_error_photo_too_large,
    ChatMediaUploadError.tooLarge => l10n.group_chat_media_error_too_large,
    ChatMediaUploadError.videoTooLong => l10n.group_chat_media_error_too_long(
      formatChatDuration(kChatMaxVideoDuration),
    ),
    ChatMediaUploadError.unsupported => l10n.group_chat_media_error_unsupported,
    ChatMediaUploadError.rateLimited =>
      l10n.group_chat_media_error_rate_limited,
    ChatMediaUploadError.disabled => l10n.group_chat_media_error_disabled,
    ChatMediaUploadError.failed => l10n.group_chat_media_upload_failed,
  };
}
