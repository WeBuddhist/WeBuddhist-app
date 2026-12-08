import 'package:dio/dio.dart';
import 'package:flutter_pecha/core/utils/app_logger.dart';

/// Why a recording came back without text.
class SpeechToTextException implements Exception {
  const SpeechToTextException({this.detail});

  /// The worker's `detail`, written to be shown to the user as is. Null when
  /// the request never got an answer (offline, timeout) or the answer had
  /// none; the app shows its own message then.
  final String? detail;

  @override
  String toString() => 'SpeechToTextException(${detail ?? 'no detail'})';
}

/// The worker's speech-to-text endpoint: one recording in, its text out.
/// Called directly, outside the app's API client, which adds auth headers
/// meant for our backend; the worker takes none.
class SpeechToTextRemoteDatasource {
  SpeechToTextRemoteDatasource({required this.dio, required this.baseUrl});

  final Dio dio;

  /// The worker host, without the path.
  final String baseUrl;

  final _logger = AppLogger('SpeechToTextRemoteDatasource');

  static const _path = '/api/v1/stt/transcribe';

  /// The text spoken in the `.m4a` recording at [filePath]; empty when no
  /// speech was heard. [language] is a hint, the app's UI language code
  /// (`bo`, `en`, `zh`, ...).
  Future<String> transcribe(String filePath, {String? language}) async {
    final uri = Uri.parse(baseUrl).resolve(_path);
    final form = FormData.fromMap({
      'audio': await MultipartFile.fromFile(
        filePath,
        filename: 'prayer.m4a',
        contentType: DioMediaType('audio', 'm4a'),
      ),
      if (language != null && language.isNotEmpty) 'language': language,
    });
    try {
      final response = await dio.postUri<Object?>(uri, data: form);
      final data = response.data;
      if (data is Map && data['text'] is String) {
        return (data['text'] as String).trim();
      }
      _logger.error('Unexpected transcribe response: $data');
      throw const SpeechToTextException();
    } on DioException catch (e) {
      final data = e.response?.data;
      final detail =
          data is Map && data['detail'] is String
              ? (data['detail'] as String).trim()
              : null;
      _logger.error(
        'Transcribe failed (${e.response?.statusCode ?? e.type.name})',
        e,
      );
      throw SpeechToTextException(
        detail: detail == null || detail.isEmpty ? null : detail,
      );
    }
  }
}
