import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter_pecha/core/config/api_config.dart';
import 'package:flutter_pecha/core/error/exceptions.dart';
import 'package:flutter_pecha/core/network/interceptors/retry_interceptor.dart';
import 'package:flutter_pecha/core/utils/app_logger.dart';
import 'package:flutter_pecha/features/onboarding/data/models/tradition_models.dart';
import 'package:flutter_pecha/features/space_create/domain/space_create_draft.dart';
import 'package:flutter_pecha/features/space_create/domain/space_manage_models.dart';

/// The v2 space endpoints, so a signed-in member can set up a practice space
/// from the app and its owner or admins can edit or delete it. They run the same handlers as Studio's `/cms/author/groups`
/// routes, with v2 names (`space_type` for `group_type`). The creator becomes
/// the space's OWNER and starts out joined.
class SpaceCreateRemoteDatasource {
  SpaceCreateRemoteDatasource({required this.dio});

  final Dio dio;
  final _logger = AppLogger('SpaceCreateRemoteDatasource');

  /// `GET /traditions`: the codes a space's tradition can take.
  Future<List<Tradition>> fetchTraditions() async {
    try {
      final response = await dio.get('/traditions');
      final data = response.data;
      final list = data is Map<String, dynamic> ? data['traditions'] : null;
      if (list is! List<dynamic>) {
        throw const ServerException('Invalid traditions response');
      }
      return list
          .whereType<Map<String, dynamic>>()
          .map(Tradition.fromJson)
          .toList(growable: false);
    } on DioException catch (e) {
      _logger.error('Dio error in fetchTraditions', e);
      throw _dioToException(e, 'Failed to load traditions');
    }
  }

  /// Uploads a device photo; returns its key.
  Future<String> uploadImageFile(File file) async {
    return _upload(
      await MultipartFile.fromFile(
        file.path,
        filename: file.path.split(Platform.pathSeparator).last,
      ),
    );
  }

  /// Uploads a bundled preset; returns its key.
  Future<String> uploadImageBytes(List<int> bytes, String filename) {
    return _upload(MultipartFile.fromBytes(bytes, filename: filename));
  }

  /// `POST /media/uploads` (v2), as Studio uploads a space's logo and banner.
  Future<String> _upload(MultipartFile file) async {
    try {
      final response = await dio.post(
        ApiConfig.mediaUploadsV2Path,
        data: FormData.fromMap({'file': file}),
      );
      final data = response.data;
      final key = data is Map<String, dynamic> ? data['key'] as String? : null;
      if (key == null || key.isEmpty) {
        throw const ServerException('Media upload returned no key');
      }
      return key;
    } on DioException catch (e) {
      _logger.error('Dio error in uploadImage', e);
      throw _dioToException(e, 'Failed to upload image');
    }
  }

  /// `POST /spaces` (v2); returns the new space's id. The space starts as a
  /// DRAFT, which the app never shows.
  Future<String> createSpace(CreateSpaceRequest request) async {
    try {
      final response = await dio.post(
        ApiConfig.spacesV2Path,
        data: request.toJson(),
        // A replay after the server saved it would create a second space.
        options: Options(extra: {RetryInterceptor.noRetryKey: true}),
      );
      final data = response.data;
      final id = data is Map<String, dynamic> ? data['id'] as String? : null;
      if (id == null || id.isEmpty) {
        throw const ServerException('Space create returned no id');
      }
      return id;
    } on DioException catch (e) {
      _logger.error('Dio error in createSpace', e);
      throw _dioToException(e, 'Failed to create space');
    }
  }

  /// `PATCH /spaces/{space_id}/status` (v2): puts the space in the app.
  Future<void> publishSpace(String spaceId) async {
    try {
      await dio.patch(
        '${ApiConfig.spacesV2Path}/$spaceId/status',
        data: {'status': 'PUBLISHED'},
      );
    } on DioException catch (e) {
      _logger.error('Dio error in publishSpace', e);
      throw _dioToException(e, 'Failed to publish space');
    }
  }

  /// `GET /spaces/{id}?view=manage` (v2): every language's text, the image
  /// keys and the links, for the Edit space form. Owners and admins only.
  Future<SpaceManageDetail> fetchSpaceForEdit(String spaceId) async {
    try {
      final response = await dio.get(
        '${ApiConfig.spacesV2Path}/$spaceId',
        queryParameters: {'view': 'manage'},
        options: Options(extra: {'no_cache': true}),
      );
      final data = response.data;
      if (data is! Map<String, dynamic>) {
        throw const ServerException('Invalid space response');
      }
      return SpaceManageDetail.fromJson(data);
    } on DioException catch (e) {
      _logger.error('Dio error in fetchSpaceForEdit', e);
      throw _dioToException(e, 'Failed to load space');
    }
  }

  /// `PATCH /spaces/{id}` (v2): only the fields in [request] change.
  Future<void> updateSpace(String spaceId, UpdateSpaceRequest request) async {
    try {
      await dio.patch(
        '${ApiConfig.spacesV2Path}/$spaceId',
        data: request.toJson(),
      );
    } on DioException catch (e) {
      _logger.error('Dio error in updateSpace', e);
      throw _dioToException(e, 'Failed to update space');
    }
  }

  /// `PUT /spaces/{id}/social-links` (v2): replaces the whole list.
  Future<void> replaceSocialLinks(
    String spaceId,
    List<SpaceSocialLink> links,
  ) async {
    try {
      await dio.put(
        '${ApiConfig.spacesV2Path}/$spaceId/social-links',
        data: {
          'social_links': [for (final link in links) link.toJson()],
        },
      );
    } on DioException catch (e) {
      _logger.error('Dio error in replaceSocialLinks', e);
      throw _dioToException(e, 'Failed to save links');
    }
  }

  /// `DELETE /spaces/{id}` (v2). Owner only; the space is soft-deleted and
  /// leaves every member's list.
  Future<void> deleteSpace(String spaceId) async {
    try {
      await dio.delete('${ApiConfig.spacesV2Path}/$spaceId');
    } on DioException catch (e) {
      _logger.error('Dio error in deleteSpace', e);
      throw _dioToException(e, 'Failed to delete space');
    }
  }

  Exception _dioToException(DioException e, String label) {
    final rejection = _nameRejection(e.response);
    if (rejection != null) return SpaceNameRejectedException(rejection);
    if (e.type == DioExceptionType.connectionTimeout ||
        e.type == DioExceptionType.sendTimeout ||
        e.type == DioExceptionType.receiveTimeout) {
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

  /// The name filter's refusal (`INAPPROPRIATE_LANGUAGE`), whose message is
  /// written for the member.
  static String? _nameRejection(Response<dynamic>? response) {
    final data = response?.data;
    final detail = data is Map<String, dynamic> ? data['detail'] : null;
    if (detail is! Map<String, dynamic>) return null;
    if (detail['code'] != 'INAPPROPRIATE_LANGUAGE') return null;
    final message = detail['message'];
    return message is String && message.isNotEmpty ? message : null;
  }
}

/// The backend's name filter refused the space's title.
class SpaceNameRejectedException implements Exception {
  const SpaceNameRejectedException(this.message);

  final String message;

  @override
  String toString() => message;
}
