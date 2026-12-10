import 'package:dio/dio.dart';
import 'package:flutter_pecha/core/error/load_error_kind.dart';
import 'package:flutter_pecha/core/network/token_provider.dart';
import 'package:flutter_pecha/core/utils/app_logger.dart';

/// Why a recording came back without text.
class SpeechToTextException implements Exception {
  const SpeechToTextException({this.detail, this.kind});

  /// The worker's `detail`, for the log. Null when the request never got an
  /// answer (offline, timeout) or the answer had none. The user reads the
  /// app's own translated message, never this.
  final String? detail;

  /// Why the request failed (no connection, too many requests, the
  /// worker's fault), for the screen to choose its message by. Null when
  /// the worker answered but gave no text, or the upload was cancelled.
  final LoadErrorKind? kind;

  @override
  String toString() => 'SpeechToTextException(${detail ?? 'no detail'})';
}

/// The worker's speech-to-text endpoint: one recording in, its text out.
/// Called on its own client, outside the app's API client, whose base URL,
/// cache and retries belong to our backend.
///
/// With the viewer's backend access token (a signed-in user's or a guest's),
/// the worker keeps the clip for that user and counts its limits per user;
/// without one it transcribes the clip and drops it. A token that can't be
/// had, or that the worker refuses (401), doesn't cost the transcript: the
/// clip goes without it.
class SpeechToTextRemoteDatasource {
  SpeechToTextRemoteDatasource({
    required this.dio,
    required this.baseUrl,
    this.tokenProvider,
  });

  final Dio dio;

  /// The worker host, without the path.
  final String baseUrl;

  /// The backend access token sent as `Authorization: Bearer`.
  final TokenProvider? tokenProvider;

  final _logger = AppLogger('SpeechToTextRemoteDatasource');

  static const _path = '/api/v1/stt/transcribe';

  /// The text spoken in the `.m4a` recording at [filePath]; empty when no
  /// speech was heard. [language] is a hint, the app's UI language code
  /// (`bo`, `en`, `zh`, ...). Cancelling [cancelToken] stops the upload.
  Future<String> transcribe(
    String filePath, {
    String? language,
    CancelToken? cancelToken,
  }) async {
    final uri = Uri.parse(baseUrl).resolve(_path);
    // A form can be sent once, so each attempt builds its own.
    Future<Response<Object?>> post(String? token) async {
      return dio.postUri<Object?>(
        uri,
        data: FormData.fromMap({
          'audio': await MultipartFile.fromFile(
            filePath,
            filename: 'prayer.m4a',
            contentType: DioMediaType('audio', 'm4a'),
          ),
          if (language != null && language.isNotEmpty) 'language': language,
        }),
        cancelToken: cancelToken,
        options: Options(
          headers: {if (token != null) 'Authorization': 'Bearer $token'},
        ),
      );
    }

    final token = await _token();
    try {
      Response<Object?> response;
      try {
        response = await post(token);
      } on DioException catch (e) {
        // The worker refused the token, not the clip: once more without it.
        if (token == null || e.response?.statusCode != 401) rethrow;
        _logger.warning('Transcribe token refused (401); sending without', e);
        response = await post(null);
      }
      final data = response.data;
      if (data is Map && data['text'] is String) {
        return (data['text'] as String).trim();
      }
      _logger.error('Unexpected transcribe response: $data');
      throw const SpeechToTextException();
    } on DioException catch (e) {
      if (CancelToken.isCancel(e)) {
        // The user left the screen; not a failure worth reporting.
        _logger.info('Transcribe cancelled');
        throw const SpeechToTextException();
      }
      final data = e.response?.data;
      final detail =
          data is Map && data['detail'] is String
              ? (data['detail'] as String).trim()
              : null;
      _logger.error(
        'Transcribe failed (${e.response?.statusCode ?? e.type.name})'
        '${detail == null || detail.isEmpty ? '' : ': $detail'}',
        e,
      );
      throw SpeechToTextException(
        detail: detail == null || detail.isEmpty ? null : detail,
        kind: loadErrorKindOf(e),
      );
    }
  }

  Future<String?> _token() async {
    try {
      final token = await tokenProvider?.getToken();
      return token == null || token.isEmpty ? null : token;
    } catch (e) {
      _logger.warning('No access token for the recording; sending without', e);
      return null;
    }
  }
}
