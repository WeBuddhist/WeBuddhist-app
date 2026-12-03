import 'package:dio/dio.dart';
import 'package:flutter_pecha/features/practice/data/datasource/my_recitation_collections_remote_datasource.dart';
import 'package:flutter_pecha/features/practice/data/models/my_recitation_collection_models.dart';
import 'package:flutter_pecha/features/practice/data/repositories/my_recitation_collections_repository.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../../helpers/fake_screen_cache_store.dart';

/// Serves the book only in the views listed in [views], and records them.
class _Datasource extends MyRecitationCollectionsRemoteDatasource {
  _Datasource({required this.views}) : super(dio: Dio());

  final Set<bool> views;
  final asked = <bool>[];

  @override
  Future<MyRecitationCollectionDetailModel> getCollectionDetail(
    String collectionId, {
    bool manage = false,
  }) async {
    asked.add(manage);
    if (!views.contains(manage)) throw Exception('404');
    return const MyRecitationCollectionDetailModel(
      id: 'c1',
      name: 'Refuge',
      items: [
        MyRecitationCollectionItemModel(
          id: 'i1',
          textId: 't1',
          audio: [
            MyRecitationCollectionItemAudioModel(
              id: 'a1',
              title: 'Monks',
              url: 'https://s3/a1?sig=new',
            ),
          ],
        ),
      ],
    );
  }
}

MyRecitationCollectionsRepository _repository(_Datasource datasource) =>
    MyRecitationCollectionsRepository(
      remoteDatasource: datasource,
      store: FakeScreenCacheStore(),
    );

void main() {
  test('reads the new link from the book', () async {
    final datasource = _Datasource(views: {false});

    final url = await _repository(
      datasource,
    ).freshAudioUrl(collectionId: 'c1', assetId: 'a1');

    expect(url, 'https://s3/a1?sig=new');
    expect(datasource.asked, [false]);
  });

  test('a draft is read in its admins\' view', () async {
    final datasource = _Datasource(views: {true});

    final url = await _repository(
      datasource,
    ).freshAudioUrl(collectionId: 'c1', assetId: 'a1');

    expect(url, 'https://s3/a1?sig=new');
    expect(datasource.asked, [false, true]);
  });

  test('a recording the book no longer offers fails', () async {
    final datasource = _Datasource(views: {false});

    expect(
      _repository(datasource).freshAudioUrl(collectionId: 'c1', assetId: 'x'),
      throwsStateError,
    );
  });
}
