import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_pecha/core/analytics/share_analytics.dart';
import 'package:flutter_pecha/core/error/exceptions.dart';
import 'package:flutter_pecha/core/network/interceptors/retry_interceptor.dart';

/// Share counts. The backend's `content_type` values are the
/// [ShareSurface.key]s.
class ShareCountRemoteDatasource {
  ShareCountRemoteDatasource({
    required Dio dio,
    this.retryDelays = const [
      Duration(seconds: 1),
      Duration(seconds: 2),
      Duration(seconds: 4),
    ],
  }) : _dio = dio;

  final Dio _dio;

  /// Waits before each resend of a share that never left the device.
  final List<Duration> retryDelays;

  /// GET /share/count
  Future<int> fetchCount(ShareSurface surface, String contentId) async {
    final response = await _dio.get<Map<String, dynamic>>(
      '/share/count',
      queryParameters: {'content_type': surface.key, 'content_id': contentId},
      options: Options(extra: {'no_cache': true}),
    );
    return _parseCount(response.data);
  }

  /// POST /share/track; returns the new count. Resent only when no connection
  /// was made. After a send or receive timeout the server may have counted
  /// it, and a guest's repeat would be counted again.
  Future<int> trackShare(
    ShareSurface surface,
    String contentId, {
    String? format,
    String? platform,
    String? channel,
  }) async {
    for (var attempt = 0; ; attempt++) {
      try {
        final response = await _dio.post<Map<String, dynamic>>(
          '/share/track',
          data: {
            'content_type': surface.key,
            'content_id': contentId,
            if (format != null) 'format': format,
            if (platform != null) 'platform': platform,
            if (channel != null) 'channel': channel,
          },
          options: Options(extra: {RetryInterceptor.noRetryKey: true}),
        );
        return _parseCount(response.data);
      } on DioException catch (e) {
        if (attempt >= retryDelays.length || !_neverSent(e)) rethrow;
      }
      await Future<void>.delayed(retryDelays[attempt]);
    }
  }

  /// Off the web, Dio reports these two only while connecting. A browser
  /// also reports a connection lost after sending as a connection error.
  static bool _neverSent(DioException e) =>
      !kIsWeb &&
      (e.type == DioExceptionType.connectionError ||
          e.type == DioExceptionType.connectionTimeout);

  int _parseCount(Map<String, dynamic>? data) {
    final count = data?['share_count'];
    if (count is! num) throw const ServerException('Missing share_count');
    return count.toInt();
  }
}
