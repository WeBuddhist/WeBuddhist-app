import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter_pecha/core/config/api_config.dart';
import 'package:flutter_pecha/core/network/interceptors/retry_interceptor.dart';
import 'package:flutter_pecha/core/utils/app_logger.dart';
import 'package:flutter_pecha/features/practice/data/models/chant_book_owner.dart';
import 'package:flutter_pecha/features/practice/data/models/my_recitation_collection_models.dart';

/// Remote datasource for chant books on v2 (`/api/v2/chant-collections`):
/// the user's own and, for its admins, a space's.
///
/// v2 forwards each call to the v1 handler of the book's owner
/// (`/users/me/recitation-collections` or
/// `/cms/author/groups/{id}/recitation-collections`), so bodies, responses
/// and ids are v1's. Only create and list take the owner; every other call
/// finds it from the book's id. A space book's admin reads pass
/// `view=manage`, without which drafts are hidden. The bearer
/// comes from `ProtectedRoutes` and `X-Timezone` (which decides "today" for
/// completions) from the timezone interceptor.
///
/// Error handling is centralised in ErrorInterceptor, which converts
/// DioExceptions to typed AppExceptions that propagate to the repository.
class MyRecitationCollectionsRemoteDatasource {
  MyRecitationCollectionsRemoteDatasource({required this.dio});

  final Dio dio;
  final _logger = AppLogger('MyRecitationCollectionsRemoteDatasource');

  static const String _base = ApiConfig.chantCollectionsV2Path;

  /// The most books the list returns at once.
  static const int maxPageSize = 50;

  /// POST /chant-collections/images
  ///
  /// Uploads a cover image and returns its storage [MyRecitationCollectionImageUploadResponse.key].
  Future<MyRecitationCollectionImageUploadResponse> uploadImage(
    File file,
  ) async {
    final formData = FormData.fromMap({
      'file': await MultipartFile.fromFile(
        file.path,
        filename: file.path.split(Platform.pathSeparator).last,
      ),
    });

    final response = await dio.post('$_base/images', data: formData);
    final data = response.data;
    if (data is! Map<String, dynamic>) {
      throw const FormatException(
        'Unexpected /chant-collections/images payload type',
      );
    }
    return MyRecitationCollectionImageUploadResponse.fromJson(data);
  }

  /// POST /chant-collections
  ///
  /// Creates a new book for [owner]: the signed-in user by default, or a
  /// space they may create content in (a space book starts as a DRAFT).
  /// Pass [CreateMyRecitationCollectionRequest.imgUrl] from a prior upload
  /// `key`, or `''` for the default cover.
  Future<MyRecitationCollectionModel> createCollection(
    CreateMyRecitationCollectionRequest request, {
    ChantBookOwner owner = ChantBookOwner.me,
  }) async {
    final response = await dio.post(
      _base,
      data: {
        'owner_type': owner.ownerType,
        if (owner is SpaceChantBookOwner) 'owner_id': owner.spaceId,
        ...request.toJson(),
      },
      // A replay after the server saved it would create a second book.
      options: Options(extra: {RetryInterceptor.noRetryKey: true}),
    );
    final data = response.data;
    if (data is! Map<String, dynamic>) {
      throw const FormatException(
        'Unexpected /chant-collections create payload type',
      );
    }
    return MyRecitationCollectionModel.fromJson(data);
  }

  /// GET /chant-collections?owner_type=..&owner_id=..
  ///
  /// [owner] defaults to the signed-in user. A space's list is its admins'
  /// (`view=manage`), with drafts, newest first. [scope] defaults to the
  /// owner's own books; [search] matches the book name. [limit] is capped
  /// at [maxPageSize], the most the API returns.
  Future<MyRecitationCollectionsPageResponse> fetchCollections({
    int skip = 0,
    int limit = 20,
    RecitationCollectionScope? scope,
    String? search,
    ChantBookOwner owner = ChantBookOwner.me,
  }) async {
    final query = search?.trim() ?? '';
    final response = await dio.get(
      _base,
      queryParameters: {
        'owner_type': owner.ownerType,
        'owner_id': owner.ownerId,
        if (owner is SpaceChantBookOwner) 'view': 'manage',
        'skip': skip,
        'limit': limit.clamp(1, maxPageSize),
        if (scope == RecitationCollectionScope.withImports)
          'include': 'imports',
        if (query.isNotEmpty) 'search': query,
      },
    );
    final data = response.data;
    if (data is! Map<String, dynamic>) {
      throw const FormatException(
        'Unexpected /chant-collections list payload type',
      );
    }
    return MyRecitationCollectionsPageResponse.fromJson(data);
  }

  /// GET /chant-collections/{collectionId}
  ///
  /// [manage] asks for a space admin's view (`view=manage`): drafts and the
  /// book's status. Without it everyone gets the public view, where a draft
  /// is a 404. It does not apply to personal books.
  Future<MyRecitationCollectionDetailModel> getCollectionDetail(
    String collectionId, {
    bool manage = false,
  }) async {
    return MyRecitationCollectionDetailModel.fromJson(
      await getCollectionDetailJson(collectionId, manage: manage),
    );
  }

  /// Raw detail as served, so the screen cache stores exactly what the API sent.
  Future<Map<String, dynamic>> getCollectionDetailJson(
    String collectionId, {
    bool manage = false,
  }) async {
    final response = await dio.get(
      '$_base/$collectionId',
      queryParameters: manage ? const {'view': 'manage'} : null,
    );
    final data = response.data;
    if (data is! Map<String, dynamic>) {
      throw const FormatException(
        'Unexpected /chant-collections detail payload type',
      );
    }
    return data;
  }

  /// DELETE /chant-collections/{collectionId}
  ///
  /// Successful response is `204 No Content`.
  Future<void> deleteCollection(String collectionId) async {
    final response = await dio.delete('$_base/$collectionId');
    final status = response.statusCode;
    if (status != null && status != 204 && status != 200) {
      throw FormatException(
        'Unexpected /chant-collections delete status: $status',
      );
    }
  }

  /// PATCH /chant-collections/{collectionId}
  ///
  /// Updates what the request sends: the name, the cover (a prior upload
  /// `key`) and who can see it. A space book's response has `items: []`, so
  /// it is not a detail to show.
  Future<MyRecitationCollectionModel> updateCollection({
    required String collectionId,
    required UpdateMyRecitationCollectionRequest request,
  }) async {
    final response = await dio.patch(
      '$_base/$collectionId',
      data: request.toJson(),
    );
    final data = response.data;
    if (data is! Map<String, dynamic>) {
      throw const FormatException(
        'Unexpected /chant-collections update payload type',
      );
    }
    return MyRecitationCollectionModel.fromJson(data);
  }

  /// DELETE /chant-collections/{collectionId}/items/{itemId}
  ///
  /// Removes one chant from a collection. [itemId] is the collection-item id
  /// (not `text_id`). Successful response is `204 No Content`.
  Future<void> deleteCollectionItem({
    required String collectionId,
    required String itemId,
  }) async {
    final response = await dio.delete('$_base/$collectionId/items/$itemId');
    final status = response.statusCode;
    if (status != null && status != 204 && status != 200) {
      throw FormatException(
        'Unexpected /chant-collections/items delete status: $status',
      );
    }
  }

  /// PATCH /chant-collections/{collectionId}/items/{itemId}
  ///
  /// Updates one collection item's fractional `display_order`, which must be
  /// unique within the book. Personal books only: a space book answers 501
  /// and is reordered with [reorderCollectionItems].
  Future<MyRecitationCollectionItemModel> updateCollectionItemDisplayOrder({
    required String collectionId,
    required String itemId,
    required double displayOrder,
  }) async {
    final request = UpdateMyRecitationCollectionItemDisplayOrderRequest(
      displayOrder: displayOrder,
    );
    final response = await dio.patch(
      '$_base/$collectionId/items/$itemId',
      data: request.toJson(),
    );
    final data = response.data;
    if (data is! Map<String, dynamic>) {
      throw const FormatException(
        'Unexpected /chant-collections/items display-order payload type',
      );
    }
    return MyRecitationCollectionItemModel.fromJson(data);
  }

  /// PUT /chant-collections/{collectionId}/items/order
  ///
  /// Space books only: sets the order of all chants at once (a personal book
  /// answers 501 and moves one item with
  /// [updateCollectionItemDisplayOrder]). Ids not in the book are ignored.
  /// Returns the book's admin detail.
  Future<MyRecitationCollectionDetailModel> reorderCollectionItems({
    required String collectionId,
    required List<String> itemIds,
  }) async {
    final response = await dio.put(
      '$_base/$collectionId/items/order',
      data: ReorderChantBookItemsRequest(itemIds: itemIds).toJson(),
    );
    final data = response.data;
    if (data is! Map<String, dynamic>) {
      throw const FormatException(
        'Unexpected /chant-collections/items/order payload type',
      );
    }
    return MyRecitationCollectionDetailModel.fromJson(data);
  }

  /// PUT /chant-collections/{collectionId}/items/{itemId}/audio
  ///
  /// Replaces the chant's recordings with [assetIds], in order; the first is
  /// its default voice and `[]` clears them. A space book accepts only its
  /// own space's library, at most
  /// [SetChantBookItemAudioRequest.maxRecordingsPerChant]. Returns the
  /// book's detail.
  Future<MyRecitationCollectionDetailModel> setCollectionItemAudio({
    required String collectionId,
    required String itemId,
    required List<String> assetIds,
  }) async {
    final response = await dio.put(
      '$_base/$collectionId/items/$itemId/audio',
      data: SetChantBookItemAudioRequest(assetIds: assetIds).toJson(),
    );
    final data = response.data;
    if (data is! Map<String, dynamic>) {
      throw const FormatException(
        'Unexpected /chant-collections/items/audio payload type',
      );
    }
    return MyRecitationCollectionDetailModel.fromJson(data);
  }

  /// POST /chant-collections/{collectionId}/items
  ///
  /// Adds chants in a single request (preserving [textIds] order) so a failed
  /// write cannot leave a partially-added chant list from client-side looping.
  Future<AddMyRecitationCollectionItemsResponse> addItemsToCollection({
    required String collectionId,
    required List<String> textIds,
  }) async {
    final uniqueIds = _uniqueNonEmptyTextIds(textIds);
    if (uniqueIds.isEmpty) {
      return AddMyRecitationCollectionItemsResponse(
        collectionId: collectionId,
        addedCount: 0,
      );
    }

    _logger.debug(
      'Adding ${uniqueIds.length} chant(s) to collection $collectionId',
    );

    final payload =
        AddMyRecitationCollectionItemsRequest(textIds: uniqueIds).toJson();
    _logger.debug('POST .../items payload: $payload');

    try {
      final response = await dio.post(
        '$_base/$collectionId/items',
        data: payload,
      );
      final data = response.data;
      if (data is! Map<String, dynamic>) {
        throw const FormatException(
          'Unexpected /chant-collections/items payload type',
        );
      }
      return AddMyRecitationCollectionItemsResponse.fromJson(data);
    } on DioException catch (e) {
      _logger.error(
        'Failed to add chants to collection $collectionId',
        e.error ?? e,
      );
      rethrow;
    }
  }

  /// GET /chant-collections/{collectionId}/completions
  ///
  /// Today's completions for the signed-in user (the API's defaults,
  /// `user_id=me` and `date=today`).
  Future<MyRecitationCollectionTodayCompletionsResponse> getTodayCompletions({
    required String collectionId,
  }) async {
    final response = await dio.get(
      '$_base/$collectionId/completions',
      options: Options(extra: {'no_cache': true}),
    );
    final data = response.data;
    if (data is! Map<String, dynamic>) {
      throw const FormatException(
        'Unexpected /chant-collections/completions payload type',
      );
    }
    return MyRecitationCollectionTodayCompletionsResponse.fromJson(data);
  }

  /// POST /chant-collections/{collectionId}/completions
  Future<void> completeChant({
    required String collectionId,
    required String chantId,
  }) async {
    final payload =
        CompleteMyRecitationCollectionChantRequest(chantId: chantId).toJson();

    try {
      _logger.debug(
        'Completing recitation $chantId in collection $collectionId',
      );
      final response = await dio.post(
        '$_base/$collectionId/completions',
        data: payload,
      );
      final status = response.statusCode;
      if (status == null || status < 200 || status >= 300) {
        throw FormatException(
          'Unexpected /chant-collections/completions status: $status',
        );
      }
    } on DioException catch (e) {
      if (e.response?.statusCode == 409) {
        _logger.info(
          'Recitation $chantId already completed (409) - treating as success',
        );
        return;
      }
      rethrow;
    }
  }

  /// GET /chant-collections/{collectionId}/completions/days
  Future<MyRecitationCollectionCompletionDaysCountResponse>
  getCompletionDaysCount({required String collectionId}) async {
    return MyRecitationCollectionCompletionDaysCountResponse.fromJson(
      await getCompletionDaysCountJson(collectionId: collectionId),
    );
  }

  Future<Map<String, dynamic>> getCompletionDaysCountJson({
    required String collectionId,
  }) async {
    final response = await dio.get(
      '$_base/$collectionId/completions/days',
      options: Options(extra: {'no_cache': true}),
    );
    final data = response.data;
    if (data is! Map<String, dynamic>) {
      throw const FormatException(
        'Unexpected /chant-collections/completions/days payload type',
      );
    }
    return data;
  }

  static List<String> _uniqueNonEmptyTextIds(List<String> textIds) {
    final seen = <String>{};
    final unique = <String>[];
    for (final raw in textIds) {
      final id = raw.trim();
      if (id.isEmpty || !seen.add(id)) continue;
      unique.add(id);
    }
    return unique;
  }
}
