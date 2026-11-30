import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter_pecha/core/config/api_config.dart';
import 'package:flutter_pecha/core/network/interceptors/retry_interceptor.dart';
import 'package:flutter_pecha/features/practice/data/models/space_chant_book_admin_models.dart';

/// A recording is still offered by a chant, so it was not deleted (409).
/// Delete again with `force` to remove it from those chants too.
class SpaceAudioAssetInUseException implements Exception {
  const SpaceAudioAssetInUseException(this.usages);

  final List<SpaceAudioAssetUsageModel> usages;

  @override
  String toString() =>
      'SpaceAudioAssetInUseException(${usages.length} chant(s))';
}

/// What space admins do around their chant books, outside a book: the
/// spaces they can add books to, and each space's audio library.
///
/// The library has no v2 route yet, so it is v1's
/// `/cms/author/groups/{spaceId}/assets` (protected by the `/cms/` rule).
/// Its writes need content rights in the space (OWNER, ADMIN, AUTHOR): 403
/// `NO_GROUP_MEMBERSHIP` otherwise, and 401 for a user with no linked
/// author. Errors propagate for the repository to map.
class SpaceChantBookAdminRemoteDatasource {
  SpaceChantBookAdminRemoteDatasource({required this.dio});

  final Dio dio;

  /// The library's page size cap.
  static const int maxAudioPageSize = 100;

  /// The spaces list's page size cap.
  static const int maxSpacesPageSize = 100;

  /// The largest recording the API takes (413 above it).
  static const int maxAudioBytes = 50 * 1024 * 1024;

  /// File types the API takes (400 for others).
  static const Set<String> audioExtensions = {
    'mp3',
    'm4a',
    'wav',
    'aac',
    'ogg',
  };

  static final Options _noCache = Options(extra: {'no_cache': true});

  /// A user with no Studio author gets a 401 here, which only means "no
  /// spaces to manage": it must not refresh the session.
  static final Options _manageList = Options(
    extra: {'no_cache': true, RetryInterceptor.noAuthRefreshKey: true},
  );

  static String _assets(String spaceId) => '/cms/author/groups/$spaceId/assets';

  /// GET /v2/spaces?view=manage
  ///
  /// Every space the caller has a member row in, any role, most recently
  /// updated first, with `my_role`. [language] picks the name's language.
  /// A user with no Studio author gets a 401, without a session refresh.
  Future<ManagedSpacesPageModel> fetchManagedSpaces({
    required String language,
    int skip = 0,
    int limit = 50,
  }) async {
    final response = await dio.get(
      ApiConfig.spacesV2Path,
      queryParameters: {
        'view': 'manage',
        'language': language,
        'skip': skip,
        'limit': limit.clamp(1, maxSpacesPageSize),
      },
      options: _manageList,
    );
    return ManagedSpacesPageModel.fromJson(_map(response, 'spaces'));
  }

  /// GET /cms/author/groups/{spaceId}/assets?asset_type=AUDIO
  ///
  /// The space's recordings, newest first. [search] matches the title.
  Future<SpaceAudioAssetsPageModel> fetchAudio({
    required String spaceId,
    int skip = 0,
    int limit = 50,
    String? search,
  }) async {
    final query = search?.trim() ?? '';
    final response = await dio.get(
      _assets(spaceId),
      queryParameters: {
        'asset_type': 'AUDIO',
        'skip': skip,
        'limit': limit.clamp(1, maxAudioPageSize),
        if (query.isNotEmpty) 'search': query,
      },
      options: _noCache,
    );
    return SpaceAudioAssetsPageModel.fromJson(_map(response, 'assets'));
  }

  /// POST /cms/author/groups/{spaceId}/assets (multipart)
  ///
  /// Adds [file] to the space's library, linked to no chant. [title]
  /// defaults to the file name on the server. [durationMs] is stored as
  /// sent; the server does not measure it. 400 for a file type outside
  /// [audioExtensions], 413 above [maxAudioBytes].
  ///
  /// Never retried on a timeout: the server may already have stored it.
  Future<SpaceAudioAssetModel> uploadAudio({
    required String spaceId,
    required File file,
    String? title,
    int? durationMs,
    void Function(int sent, int total)? onSendProgress,
    CancelToken? cancelToken,
  }) async {
    final trimmedTitle = title?.trim() ?? '';
    final formData = FormData.fromMap({
      'file': await MultipartFile.fromFile(
        file.path,
        filename: file.path.split(Platform.pathSeparator).last,
      ),
      'asset_type': 'AUDIO',
      if (trimmedTitle.isNotEmpty) 'title': trimmedTitle,
      if (durationMs != null) 'duration_ms': durationMs.toString(),
    });
    final response = await dio.post(
      _assets(spaceId),
      data: formData,
      onSendProgress: onSendProgress,
      cancelToken: cancelToken,
      options: Options(
        sendTimeout: const Duration(minutes: 5),
        receiveTimeout: const Duration(minutes: 2),
        extra: {RetryInterceptor.noRetryKey: true},
      ),
    );
    return SpaceAudioAssetModel.fromJson(_map(response, 'asset upload'));
  }

  /// PATCH /cms/author/groups/{spaceId}/assets/{assetId}
  ///
  /// Renames a recording (400 when [title] is blank).
  Future<SpaceAudioAssetModel> renameAudio({
    required String spaceId,
    required String assetId,
    required String title,
  }) async {
    final response = await dio.patch(
      '${_assets(spaceId)}/$assetId',
      data: {'title': title.trim()},
    );
    return SpaceAudioAssetModel.fromJson(_map(response, 'asset update'));
  }

  /// DELETE /cms/author/groups/{spaceId}/assets/{assetId}[?force=true]
  ///
  /// Throws [SpaceAudioAssetInUseException] when chants still offer it.
  /// [force] removes it from them too, and from members' chosen voices.
  Future<void> deleteAudio({
    required String spaceId,
    required String assetId,
    bool force = false,
  }) async {
    try {
      await dio.delete(
        '${_assets(spaceId)}/$assetId',
        queryParameters: force ? const {'force': true} : null,
      );
    } on DioException catch (e) {
      final usages = _usagesOf(e);
      if (usages != null) throw SpaceAudioAssetInUseException(usages);
      rethrow;
    }
  }

  /// The 409 body: `{detail, usages: [...]}`, or null for any other error.
  static List<SpaceAudioAssetUsageModel>? _usagesOf(DioException e) {
    if (e.response?.statusCode != 409) return null;
    final data = e.response?.data;
    if (data is! Map<String, dynamic>) return const [];
    final rows = data['usages'];
    if (rows is! List) return const [];
    return rows
        .whereType<Map<String, dynamic>>()
        .map(SpaceAudioAssetUsageModel.fromJson)
        .toList(growable: false);
  }

  static Map<String, dynamic> _map(Response<dynamic> response, String what) {
    final data = response.data;
    if (data is! Map<String, dynamic>) {
      throw FormatException('Unexpected $what payload type');
    }
    return data;
  }
}
