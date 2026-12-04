import 'package:dio/dio.dart';
import 'package:flutter_pecha/core/config/api_config.dart';
import 'package:flutter_pecha/core/error/exceptions.dart';
import 'package:flutter_pecha/core/network/interceptors/retry_interceptor.dart';
import 'package:flutter_pecha/core/utils/app_logger.dart';
import 'package:flutter_pecha/features/space_practices/domain/space_accumulator_models.dart';

/// The v2 calls behind a space's Practices: its accumulators and the
/// mantras they can use. Chant books have their own datasource
/// (`/chant-collections`).
///
/// Writes need content rights in the space (OWNER, ADMIN, AUTHOR); others
/// get 403.
class SpacePracticesRemoteDatasource {
  SpacePracticesRemoteDatasource({required this.dio});

  final Dio dio;
  final _logger = AppLogger('SpacePracticesRemoteDatasource');

  static final Options _noCache = Options(extra: {'no_cache': true});

  static String _accumulation(String id) =>
      '${ApiConfig.accumulationsV2Path}/$id';

  /// `POST /accumulations` with `owner_type=space`; returns the new id.
  Future<String> createAccumulator(
    String spaceId,
    SpaceAccumulatorRequest request,
  ) async {
    try {
      final response = await dio.post(
        ApiConfig.accumulationsV2Path,
        data: request.toCreateJson(spaceId),
        // A replay after the server saved it would create a second one.
        options: Options(extra: {RetryInterceptor.noRetryKey: true}),
      );
      final data = response.data;
      final id = data is Map<String, dynamic> ? data['id'] : null;
      if (id is! String || id.isEmpty) {
        throw const ServerException('Accumulator create returned no id');
      }
      return id;
    } on DioException catch (e) {
      _logger.error('Creating the accumulator failed', e);
      throw _dioToException(e, 'Failed to create accumulator');
    }
  }

  /// `GET /accumulations/{id}?view=manage`: the accumulator as its admins
  /// edit it.
  Future<SpaceAccumulatorDetail> fetchAccumulatorForEdit(String id) async {
    try {
      final response = await dio.get(
        _accumulation(id),
        queryParameters: {'view': 'manage'},
        options: _noCache,
      );
      final data = response.data;
      if (data is! Map<String, dynamic>) {
        throw const ServerException('Invalid accumulator response');
      }
      return SpaceAccumulatorDetail.fromJson(data);
    } on DioException catch (e) {
      _logger.error('Loading the accumulator failed', e);
      throw _dioToException(e, 'Failed to load accumulator');
    }
  }

  /// `PATCH /accumulations/{id}`.
  Future<void> updateAccumulator(
    String id,
    SpaceAccumulatorRequest request,
  ) async {
    try {
      await dio.patch(_accumulation(id), data: request.toUpdateJson());
    } on DioException catch (e) {
      _logger.error('Saving the accumulator failed', e);
      throw _dioToException(e, 'Failed to update accumulator');
    }
  }

  /// `DELETE /accumulations/{id}`.
  Future<void> deleteAccumulator(String id) async {
    try {
      await dio.delete(_accumulation(id));
    } on DioException catch (e) {
      _logger.error('Deleting the accumulator failed', e);
      throw _dioToException(e, 'Failed to delete accumulator');
    }
  }

  /// `GET /mantras?owner_type=space&owner_id=`: the shared library and the
  /// space's own mantras, in one list. [language] picks the titles' language.
  Future<List<SpaceMantraOption>> fetchSpaceMantras(
    String spaceId, {
    String? language,
  }) async {
    try {
      final response = await dio.get(
        ApiConfig.mantrasV2Path,
        queryParameters: {
          'owner_type': 'space',
          'owner_id': spaceId,
          if (language != null) 'language': language,
        },
      );
      final data = response.data;
      final list = data is Map<String, dynamic> ? data['mantras'] : null;
      if (list is! List<dynamic>) {
        throw const ServerException('Invalid mantras response');
      }
      return [
        for (final item in list.whereType<Map<String, dynamic>>())
          if (item['id'] is String) SpaceMantraOption.fromJson(item),
      ];
    } on DioException catch (e) {
      _logger.error('Loading the mantras failed', e);
      throw _dioToException(e, 'Failed to load mantras');
    }
  }

  Exception _dioToException(DioException e, String label) {
    if (e.type == DioExceptionType.connectionTimeout ||
        e.type == DioExceptionType.receiveTimeout ||
        e.type == DioExceptionType.sendTimeout) {
      return const NetworkException('Connection timeout');
    }
    if (e.type == DioExceptionType.connectionError) {
      return const NetworkException('No internet connection');
    }
    final statusCode = e.response?.statusCode;
    if (statusCode == 401) return const AuthenticationException('Unauthorized');
    if (statusCode == 403) return const AuthorizationException('Forbidden');
    if (statusCode == 429) {
      return const RateLimitException('Too many requests');
    }
    return ServerException('$label: ${statusCode ?? 'network error'}');
  }
}
