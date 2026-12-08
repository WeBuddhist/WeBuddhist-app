import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter_pecha/core/config/api_config.dart';
import 'package:flutter_pecha/core/error/exceptions.dart';
import 'package:flutter_pecha/core/network/interceptors/retry_interceptor.dart';
import 'package:flutter_pecha/features/mala/data/datasources/mala_appearance_remote_datasource.dart';
import 'package:flutter_pecha/features/mala/data/models/mala_request_model.dart';
import 'package:flutter_pecha/features/mala/data/models/space_mantra_model.dart';
import 'package:flutter_pecha/features/mala/domain/entities/mala_skin.dart';

/// A space's own mantras on the v2 API. Creating one needs an author of
/// that space. Errors are Dio's, unwrapped, for the repository to map.
class SpaceMantraRemoteDatasource {
  SpaceMantraRemoteDatasource({required this.dio});

  final Dio dio;

  /// `GET /mantras?owner_type=space&owner_id=`. Members only, so it sends
  /// the token. The answer holds the platform's mantras too, with no owner
  /// field to tell them apart: see [platformIds].
  Future<List<SpaceMantraModel>> list(String spaceId) async {
    final response = await dio.get<Object>(
      ApiConfig.mantrasV2Path,
      queryParameters: {'owner_type': 'space', 'owner_id': spaceId},
    );
    return _readMantras(response.data);
  }

  /// Ids of the platform's own mantras (`GET /mantras`, owner_type platform
  /// by default), to take out of a space's [list].
  Future<Set<String>> platformIds() async {
    final response = await dio.get<Object>(ApiConfig.mantrasV2Path);
    return {
      for (final model in _readMantras(response.data))
        if (model.id.isNotEmpty) model.id,
    };
  }

  static List<SpaceMantraModel> _readMantras(Object? data) {
    final items =
        data is Map<String, dynamic>
            ? data['mantras']
            : data is List
            ? data
            : null;
    if (items is! List) return const [];
    return [
      for (final item in items)
        if (item is Map<String, dynamic>) SpaceMantraModel.fromJson(item),
    ];
  }

  /// `POST /mantras` with [body] from `buildCreateSpaceMantraBody`.
  Future<SpaceMantraModel> create(Map<String, dynamic> body) async {
    final response = await dio.post<Object>(
      ApiConfig.mantrasV2Path,
      data: body,
      // A network retry after the server stored it would make two malas.
      options: Options(extra: {RetryInterceptor.noRetryKey: true}),
    );
    final data = response.data;
    if (data is! Map<String, dynamic>) {
      throw const ServerException('Unexpected create mantra payload');
    }
    final model = SpaceMantraModel.fromJson(data);
    if (model.id.isEmpty) {
      throw const ServerException('Create mantra returned no id');
    }
    return model;
  }

  /// `POST /mantras/images?mantra_id=`: uploads [file] and returns its S3
  /// key ('original' size), for [setDeityImage].
  Future<String> uploadImage(String mantraId, File file) async {
    final formData = FormData.fromMap({
      'file': await MultipartFile.fromFile(
        file.path,
        filename: file.path.split(Platform.pathSeparator).last,
      ),
    });
    final response = await dio.post<Object>(
      '${ApiConfig.mantrasV2Path}/images',
      queryParameters: {'mantra_id': mantraId},
      data: formData,
    );
    final data = response.data;
    final key = data is Map<String, dynamic> ? data['key'] : null;
    if (key is! String || key.isEmpty) {
      throw const ServerException('Mantra image upload returned no key');
    }
    return key;
  }

  /// `PUT /mantras/{id}/deity-images`: makes the uploaded [imageKey] the
  /// mantra's only, and so default, image.
  Future<void> setDeityImage(String mantraId, String imageKey) async {
    await dio.put<Object>(
      '${ApiConfig.mantrasV2Path}/$mantraId/deity-images',
      data: [
        {'image_key': imageKey, 'is_default': true, 'display_order': 0},
      ],
    );
  }

  static String _requestsPath(String spaceId) =>
      '${ApiConfig.spacesV2Path}/$spaceId/mala-requests';

  /// `POST /spaces/{id}/mala-requests/images`: uploads [file] (JPG, PNG or
  /// WebP, up to 5 MB) and returns its key, for `background_image_key`.
  Future<String> uploadRequestImage(String spaceId, File file) async {
    final formData = FormData.fromMap({
      'file': await MultipartFile.fromFile(
        file.path,
        filename: file.path.split(Platform.pathSeparator).last,
      ),
    });
    final response = await dio.post<Object>(
      '${_requestsPath(spaceId)}/images',
      data: formData,
    );
    final data = response.data;
    final key = data is Map<String, dynamic> ? data['key'] : null;
    if (key is! String || key.isEmpty) {
      throw const ServerException('Mala request image upload returned no key');
    }
    return key;
  }

  /// `POST /spaces/{id}/mala-requests` with [body] from
  /// `buildMalaRequestBody`. Needs an owner, admin or author of the space.
  Future<MalaRequestModel> createRequest(
    String spaceId,
    Map<String, dynamic> body,
  ) async {
    final response = await dio.post<Object>(
      _requestsPath(spaceId),
      data: body,
      // A network retry after the server stored it would send the team two
      // requests.
      options: Options(extra: {RetryInterceptor.noRetryKey: true}),
    );
    final data = response.data;
    if (data is! Map<String, dynamic>) {
      throw const ServerException('Unexpected mala request payload');
    }
    final model = MalaRequestModel.fromJson(data);
    if (model.id.isEmpty) {
      throw const ServerException('Mala request returned no id');
    }
    return model;
  }

  /// `GET /spaces/{id}/mala-requests?status=`: the space's requests, newest
  /// first. One page of the API's largest size: a space has few open
  /// requests at a time.
  Future<List<MalaRequestModel>> listRequests(
    String spaceId, {
    required String status,
  }) async {
    final response = await dio.get<Object>(
      _requestsPath(spaceId),
      queryParameters: {'status': status, 'skip': 0, 'limit': 100},
    );
    final data = response.data;
    final items = data is Map<String, dynamic> ? data['requests'] : null;
    if (items is! List) return const [];
    return [
      for (final item in items)
        if (item is Map<String, dynamic>) MalaRequestModel.fromJson(item),
    ];
  }

  /// `GET /mala-skins?owner_type=space&owner_id=`: bead skins the space
  /// added itself, offered next to the platform's.
  Future<List<MalaSkin>> skins(String spaceId) async {
    final response = await dio.get<Map<String, dynamic>>(
      ApiConfig.malaSkinsV2Path,
      queryParameters: {'owner_type': 'space', 'owner_id': spaceId},
    );
    return parseMalaSkins(response.data);
  }
}
