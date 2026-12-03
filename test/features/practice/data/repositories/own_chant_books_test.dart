import 'package:dio/dio.dart';
import 'package:flutter_pecha/features/practice/data/datasource/my_recitation_collections_remote_datasource.dart';
import 'package:flutter_pecha/features/practice/data/models/chant_book_owner.dart';
import 'package:flutter_pecha/features/practice/data/models/my_recitation_collection_models.dart';
import 'package:flutter_pecha/features/practice/data/repositories/my_recitation_collections_repository.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../../helpers/fake_screen_cache_store.dart';

/// Serves [total] own books, [pageSize] or fewer at a time, and records the
/// requests.
class _PagedDatasource extends MyRecitationCollectionsRemoteDatasource {
  _PagedDatasource(this.total) : super(dio: Dio());

  final int total;
  final requests = <(int skip, int limit, RecitationCollectionScope? scope)>[];
  final owners = <ChantBookOwner>[];

  @override
  Future<MyRecitationCollectionsPageResponse> fetchCollections({
    int skip = 0,
    int limit = 20,
    RecitationCollectionScope? scope,
    String? search,
    ChantBookOwner owner = ChantBookOwner.me,
  }) async {
    requests.add((skip, limit, scope));
    owners.add(owner);
    final end = (skip + limit).clamp(0, total);
    return MyRecitationCollectionsPageResponse(
      collections: [
        for (var i = skip; i < end; i++)
          MyRecitationCollectionModel(id: 'b$i', name: 'Book $i'),
      ],
      skip: skip,
      limit: limit,
      total: total,
    );
  }
}

void main() {
  test('reads every page of the user\'s own books', () async {
    final datasource = _PagedDatasource(120);
    final repository = MyRecitationCollectionsRepository(
      remoteDatasource: datasource,
      store: FakeScreenCacheStore(),
    );

    final result = await repository.getOwnCollections(pageSize: 50);

    final books = result.getOrElse((_) => throw StateError('failed'));
    expect(books.map((b) => b.id), [for (var i = 0; i < 120; i++) 'b$i']);
    expect(datasource.requests, [
      (0, 50, RecitationCollectionScope.own),
      (50, 50, RecitationCollectionScope.own),
      (100, 50, RecitationCollectionScope.own),
    ]);
  });

  test('stops after maxPages even if total says there is more', () async {
    final datasource = _PagedDatasource(1000);
    final repository = MyRecitationCollectionsRepository(
      remoteDatasource: datasource,
      store: FakeScreenCacheStore(),
    );

    await repository.getOwnCollections(pageSize: 10, maxPages: 3);

    expect(datasource.requests, hasLength(3));
  });

  test('reads every page of a space\'s books as that space', () async {
    final datasource = _PagedDatasource(70);
    final repository = MyRecitationCollectionsRepository(
      remoteDatasource: datasource,
      store: FakeScreenCacheStore(),
    );

    final result = await repository.getSpaceCollections('s1', pageSize: 50);

    expect(result.getOrElse((_) => throw StateError('failed')), hasLength(70));
    expect(datasource.owners, [
      const SpaceChantBookOwner('s1'),
      const SpaceChantBookOwner('s1'),
    ]);
  });
}
