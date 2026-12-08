import 'package:dio/dio.dart';
import 'package:flutter_pecha/core/config/api_config.dart';
import 'package:flutter_pecha/core/network/v2_keys.dart';
import 'package:flutter_pecha/features/group_profile/data/models/group_practice_model.dart';
import 'package:flutter_pecha/features/group_profile/domain/entities/group_practice.dart';

/// `membership` of `GET /spaces/practices` (v2).
enum SpaceMembership {
  /// Spaces the user joined.
  joined('joined'),

  /// Published public spaces the user has not joined.
  notJoined('not_joined'),

  /// Both.
  all('all');

  const SpaceMembership(this.apiValue);
  final String apiValue;
}

/// Space practices from the practices feed, one type per request (chant
/// books ask for `types=collection`) so only that type comes back and
/// counts toward `total`. Kept apart from the group profile datasource,
/// whose feed method serves every practice type in one list.
///
/// Every read skips the HTTP cache, as the group profile datasource does
/// for these paths: the feed carries the caller's `is_joined`, and a
/// pull-to-refresh must see a chant added to a book since the last read.
/// The Chants page keeps loaded results itself (`cacheSuccessFor`).
class SpaceChantBooksRemoteDatasource {
  SpaceChantBooksRemoteDatasource({required this.dio});

  final Dio dio;

  static final Options _noCache = Options(extra: {'no_cache': true});

  /// GET /spaces/practices?types=collection (v2)
  ///
  /// [search] matches chant-book names; [spaceId] keeps one space's
  /// books. Errors propagate for the repository to map.
  Future<GroupPracticesPage> fetchChantBooks({
    required SpaceMembership membership,
    required String language,
    required int skip,
    required int limit,
    String? search,
    String? spaceId,
  }) {
    return fetchPractices(
      type: GroupPracticeType.collection,
      membership: membership,
      language: language,
      skip: skip,
      limit: limit,
      search: search,
      spaceId: spaceId,
    );
  }

  /// GET /spaces/practices?types=[type] (v2)
  ///
  /// One practice type from the spaces feed, so a page of plans is not
  /// crowded out by the other types. Errors propagate.
  Future<GroupPracticesPage> fetchPractices({
    required GroupPracticeType type,
    required SpaceMembership membership,
    required String language,
    required int skip,
    required int limit,
    String? search,
    String? spaceId,
  }) async {
    final query = search?.trim() ?? '';
    final response = await dio.get(
      ApiConfig.spacePracticesV2Path,
      queryParameters: {
        'types': type.name,
        'membership': membership.apiValue,
        'language': language,
        'skip': skip,
        'limit': limit,
        if (query.isNotEmpty) 'search': query,
        if (spaceId != null) 'space_id': spaceId,
      },
      options: _noCache,
    );
    // v2 says `space` in keys where the model reads v1's `group`.
    final data = v1KeysFromV2(response.data);
    if (data is! Map<String, dynamic>) {
      throw const FormatException('Unexpected /spaces/practices payload type');
    }
    return GroupPracticesPageModel.fromJson(data).toEntity();
  }

  /// GET /author/groups/recitation-collections/{collectionId}
  ///
  /// The feed sends no items, so each book's chants come from its detail.
  Future<GroupRecitationCollection> fetchChantBookDetail(
    String collectionId,
  ) async {
    final response = await dio.get(
      '/author/groups/recitation-collections/$collectionId',
      options: _noCache,
    );
    final data = response.data;
    if (data is! Map<String, dynamic>) {
      throw const FormatException(
        'Unexpected /author/groups/recitation-collections payload type',
      );
    }
    return GroupRecitationCollectionModel.fromJson(data).toEntity();
  }
}
