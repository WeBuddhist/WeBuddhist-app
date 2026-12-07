import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_pecha/core/network/interceptors/retry_interceptor.dart';
import 'package:flutter_pecha/features/practice/data/datasource/my_recitation_collections_remote_datasource.dart';
import 'package:flutter_pecha/features/practice/data/models/chant_book_owner.dart';
import 'package:flutter_pecha/features/practice/data/models/my_recitation_collection_models.dart';
import 'package:flutter_test/flutter_test.dart';

class _FakeAdapter implements HttpClientAdapter {
  _FakeAdapter(this._onFetch);

  final Future<ResponseBody> Function(RequestOptions options) _onFetch;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) => _onFetch(options);

  @override
  void close({bool force = false}) {}
}

ResponseBody _jsonBody(Object data) {
  return ResponseBody.fromString(
    jsonEncode(data),
    200,
    headers: {
      Headers.contentTypeHeader: [Headers.jsonContentType],
    },
  );
}

MyRecitationCollectionsRemoteDatasource _datasource(
  Future<ResponseBody> Function(RequestOptions) onFetch,
) {
  final dio = Dio(BaseOptions(baseUrl: 'https://api.test'));
  dio.httpClientAdapter = _FakeAdapter(onFetch);
  return MyRecitationCollectionsRemoteDatasource(dio: dio);
}

Map<String, dynamic> _collection(String id, String name, int count) => {
  'id': id,
  'name': name,
  'img_url': 'https://img.test/$id.webp',
  'item_count': count,
  'created_at': '2026-09-07T08:49:25.279166',
  'updated_at': '2026-09-07T08:49:25.279166',
};

void main() {
  test('parses the collections page', () {
    final page = MyRecitationCollectionsPageResponse.fromJson({
      'collections': [
        _collection('c1', 'the', 1),
        _collection('c2', 'prayers', 5),
      ],
      'skip': 0,
      'limit': 20,
      'total': 2,
    });

    expect(page.collections.map((c) => c.name), ['the', 'prayers']);
    expect(page.collections.first.itemCount, 1);
    expect(page.collections.first.imgUrl, 'https://img.test/c1.webp');
    expect(page.total, 2);
    expect(page.hasMore, isFalse);
  });

  Future<RequestOptions> capture(
    Future<void> Function(MyRecitationCollectionsRemoteDatasource ds) call, {
    Object body = const <String, dynamic>{},
  }) async {
    RequestOptions? requested;
    final ds = _datasource((options) async {
      requested = options;
      return _jsonBody(body);
    });
    await call(ds);
    return requested!;
  }

  const emptyPage = {'collections': [], 'skip': 0, 'limit': 20, 'total': 0};

  test('fetchCollections lists the user\'s own books on v2', () async {
    Uri? requested;
    final ds = _datasource((options) async {
      requested = options.uri;
      return _jsonBody({
        'collections': [_collection('c1', 'the', 1)],
        'skip': 0,
        'limit': 20,
        'total': 1,
      });
    });

    final page = await ds.fetchCollections(skip: 0, limit: 20);

    // https://api.test/../v2/... resolves to /v2/...: on the real base URL
    // (…/api/v1) that is /api/v2/chant-collections.
    expect(requested!.path, '/v2/chant-collections');
    expect(requested!.queryParameters, {
      'owner_type': 'user',
      'owner_id': 'me',
      'skip': '0',
      'limit': '20',
    });
    expect(page.collections.single.id, 'c1');
  });

  test(
    'fetchCollections adds imports and search, and caps limit at 50',
    () async {
      final options = await capture(
        (ds) => ds.fetchCollections(
          skip: 50,
          limit: 200,
          scope: RecitationCollectionScope.withImports,
          search: ' refuge ',
        ),
        body: emptyPage,
      );

      expect(options.uri.queryParameters, {
        'owner_type': 'user',
        'owner_id': 'me',
        'skip': '50',
        'limit': '50',
        'include': 'imports',
        'search': 'refuge',
      });
    },
  );

  test('createCollection sends owner_type user', () async {
    final options = await capture(
      (ds) => ds.createCollection(
        const CreateMyRecitationCollectionRequest(name: 'Refuge', imgUrl: ''),
      ),
      body: {'id': 'c1', 'name': 'Refuge'},
    );

    expect(options.method, 'POST');
    expect(options.uri.path, '/v2/chant-collections');
    expect(options.data, {
      'owner_type': 'user',
      'name': 'Refuge',
      'img_url': '',
    });
    // A network retry could create a second book.
    expect(options.extra[RetryInterceptor.noRetryKey], isTrue);
  });

  test('createCollection sends a space as owner_type space', () async {
    final options = await capture(
      (ds) => ds.createCollection(
        const CreateMyRecitationCollectionRequest(name: 'Refuge', imgUrl: ''),
        owner: const SpaceChantBookOwner('s1'),
      ),
      body: {'id': 'c1', 'name': 'Refuge', 'group_id': 's1', 'status': 'DRAFT'},
    );

    expect(options.data, {
      'owner_type': 'space',
      'owner_id': 's1',
      'name': 'Refuge',
      'img_url': '',
    });
  });

  test('a space\'s list and detail ask for the admin view', () async {
    final list = await capture(
      (ds) => ds.fetchCollections(owner: const SpaceChantBookOwner('s1')),
      body: emptyPage,
    );
    expect(list.uri.queryParameters, {
      'owner_type': 'space',
      'owner_id': 's1',
      'view': 'manage',
      'skip': '0',
      'limit': '20',
    });

    final detail = await capture(
      (ds) => ds.getCollectionDetailJson('c1', manage: true),
    );
    expect(detail.uri.path, '/v2/chant-collections/c1');
    expect(detail.uri.queryParameters, {'view': 'manage'});

    final personal = await capture((ds) => ds.getCollectionDetailJson('c1'));
    expect(personal.uri.queryParameters, isEmpty);
  });

  test('status, reorder and audio send their bodies', () async {
    final status = await capture(
      (ds) => ds.updateCollection(
        collectionId: 'c1',
        request: const UpdateMyRecitationCollectionRequest(
          status: ChantBookStatus.private,
        ),
      ),
      body: {'id': 'c1', 'name': 'Refuge'},
    );
    expect(status.data, {'status': 'PRIVATE'});

    const detail = {'id': 'c1', 'group_id': 's1', 'name': 'R', 'items': []};
    final order = await capture(
      (ds) =>
          ds.reorderCollectionItems(collectionId: 'c1', itemIds: ['i2', 'i1']),
      body: detail,
    );
    expect(
      (order.method, order.uri.path),
      ('PUT', '/v2/chant-collections/c1/items/order'),
    );
    expect(order.data, {
      'item_ids': ['i2', 'i1'],
    });

    final audio = await capture(
      (ds) => ds.setCollectionItemAudio(
        collectionId: 'c1',
        itemId: 'i1',
        assetIds: ['a2', 'a1'],
      ),
      body: detail,
    );
    expect(
      (audio.method, audio.uri.path),
      ('PUT', '/v2/chant-collections/c1/items/i1/audio'),
    );
    expect(audio.data, {
      'asset_ids': ['a2', 'a1'],
    });
  });

  test('every chant book call goes to its v2 route', () async {
    Future<(String, String)> route(
      Future<void> Function(MyRecitationCollectionsRemoteDatasource ds) call, {
      Object body = const <String, dynamic>{},
    }) async {
      final options = await capture(call, body: body);
      return (options.method, options.uri.path);
    }

    const item = {'id': 'i1', 'text_id': 't1'};
    expect(await route((ds) => ds.getCollectionDetailJson('c1')), (
      'GET',
      '/v2/chant-collections/c1',
    ));
    expect(
      await route(
        (ds) => ds.updateCollection(
          collectionId: 'c1',
          request: const UpdateMyRecitationCollectionRequest(name: 'New'),
        ),
        body: {'id': 'c1', 'name': 'New'},
      ),
      ('PATCH', '/v2/chant-collections/c1'),
    );
    expect(await route((ds) => ds.deleteCollection('c1')), (
      'DELETE',
      '/v2/chant-collections/c1',
    ));
    expect(
      await route(
        (ds) => ds.addItemsToCollection(collectionId: 'c1', textIds: ['t1']),
        body: {'collection_id': 'c1', 'added_count': 1, 'items': []},
      ),
      ('POST', '/v2/chant-collections/c1/items'),
    );
    expect(
      await route(
        (ds) => ds.updateCollectionItemDisplayOrder(
          collectionId: 'c1',
          itemId: 'i1',
          displayOrder: 2.5,
        ),
        body: item,
      ),
      ('PATCH', '/v2/chant-collections/c1/items/i1'),
    );
    expect(
      await route(
        (ds) => ds.deleteCollectionItem(collectionId: 'c1', itemId: 'i1'),
      ),
      ('DELETE', '/v2/chant-collections/c1/items/i1'),
    );
    expect(
      await route(
        (ds) => ds.getTodayCompletions(collectionId: 'c1'),
        body: {'completed_chant_ids': [], 'date': '2026-11-29'},
      ),
      ('GET', '/v2/chant-collections/c1/completions'),
    );
    expect(
      await route((ds) => ds.completeChant(collectionId: 'c1', chantId: 'i1')),
      ('POST', '/v2/chant-collections/c1/completions'),
    );
    expect(
      await route(
        (ds) => ds.getCompletionDaysCountJson(collectionId: 'c1'),
        body: {'collection_id': 'c1', 'day_count': 3},
      ),
      ('GET', '/v2/chant-collections/c1/completions/days'),
    );
  });
}
