import 'dart:io';

import 'package:fpdart/fpdart.dart';
import 'package:flutter_pecha/core/cache/screen_cache/screen_cache_key.dart';
import 'package:flutter_pecha/core/cache/screen_cache/screen_cache_source.dart';
import 'package:flutter_pecha/core/cache/screen_cache/screen_cache_store.dart';
import 'package:flutter_pecha/core/error/exception_mapper.dart';
import 'package:flutter_pecha/core/error/failures.dart';
import 'package:flutter_pecha/features/practice/data/datasource/my_recitation_collections_remote_datasource.dart';
import 'package:flutter_pecha/features/practice/data/models/chant_book_owner.dart';
import 'package:flutter_pecha/features/practice/data/models/my_recitation_collection_models.dart';

class MyRecitationCollectionsRepository {
  final MyRecitationCollectionsRemoteDatasource remoteDatasource;
  final ScreenCacheStore store;

  MyRecitationCollectionsRepository({
    required this.remoteDatasource,
    required this.store,
  });

  /// Stored detail first, then revalidated in the background.
  Stream<Either<Failure, MyRecitationCollectionDetailModel>>
  watchCollectionDetail(String collectionId, {bool manage = false}) =>
      collectionDetailSource(collectionId, manage: manage).watch();

  Future<Either<Failure, MyRecitationCollectionDetailModel>>
  refreshCollectionDetail(String collectionId, {bool manage = false}) =>
      collectionDetailSource(collectionId, manage: manage).refresh();

  Stream<Either<Failure, int>> watchCompletionDaysCount(String collectionId) =>
      completionDaysCountSource(collectionId).watch();

  /// Always fetches; use after a completion so the count is current.
  Future<Either<Failure, int>> refreshCompletionDaysCount(
    String collectionId,
  ) => completionDaysCountSource(collectionId).refresh();

  // Built synchronously so a screen can seed its first frame.
  //
  // [manage] reads a space book's admin view, cached apart from the public
  // one so a member's copy never shows a draft or an admin a stale one.
  ScreenCacheSource<MyRecitationCollectionDetailModel> collectionDetailSource(
    String collectionId, {
    bool manage = false,
  }) {
    return ScreenCacheSource(
      store: store,
      key: ScreenCacheKey.user(
        'recitation_collection',
        userId: store.currentUserIdSync,
        language: 'all',
        params: [collectionId, if (manage) 'manage'],
      ),
      fetchJson:
          () => remoteDatasource.getCollectionDetailJson(
            collectionId,
            manage: manage,
          ),
      fromJson:
          (json) => MyRecitationCollectionDetailModel.fromJson(
            json as Map<String, dynamic>,
          ),
      failureMessage: 'Failed to load collection',
    );
  }

  ScreenCacheSource<int> completionDaysCountSource(String collectionId) {
    return ScreenCacheSource(
      store: store,
      key: ScreenCacheKey.user(
        'recitation_collection_days',
        userId: store.currentUserIdSync,
        language: 'all',
        params: [collectionId],
      ),
      fetchJson:
          () => remoteDatasource.getCompletionDaysCountJson(
            collectionId: collectionId,
          ),
      fromJson:
          (json) =>
              MyRecitationCollectionCompletionDaysCountResponse.fromJson(
                json as Map<String, dynamic>,
              ).dayCount,
      failureMessage: 'Failed to load completion day count',
    );
  }

  Future<Either<Failure, MyRecitationCollectionImageUploadResponse>>
  uploadImage(File file) async {
    try {
      final result = await remoteDatasource.uploadImage(file);
      return Right(result);
    } catch (e) {
      return Left(
        ExceptionMapper.map(e, context: 'Failed to upload collection image'),
      );
    }
  }

  Future<Either<Failure, MyRecitationCollectionModel>> createCollection({
    required String name,
    required String imgUrl,
    ChantBookOwner owner = ChantBookOwner.me,
  }) async {
    try {
      final result = await remoteDatasource.createCollection(
        CreateMyRecitationCollectionRequest(name: name, imgUrl: imgUrl),
        owner: owner,
      );
      return Right(result);
    } catch (e) {
      return Left(
        ExceptionMapper.map(e, context: 'Failed to create collection'),
      );
    }
  }

  /// Every one of the user's own chant books, without imported ones: the
  /// books a chant can be added to. Read [pageSize] at a time, stopping
  /// after [maxPages] so a server that misreports `total` can't loop.
  Future<Either<Failure, List<MyRecitationCollectionModel>>> getOwnCollections({
    int pageSize = 50,
    int maxPages = 20,
  }) async {
    try {
      final books = <MyRecitationCollectionModel>[];
      for (var i = 0; i < maxPages; i++) {
        final page = await remoteDatasource.fetchCollections(
          skip: books.length,
          limit: pageSize,
          scope: RecitationCollectionScope.own,
        );
        books.addAll(page.collections);
        if (page.collections.isEmpty || books.length >= page.total) break;
      }
      return Right(books);
    } catch (e) {
      return Left(
        ExceptionMapper.map(e, context: 'Failed to load chant books'),
      );
    }
  }

  /// All of a space's own chant books in its admins' view (drafts
  /// included), newest first, read [pageSize] at a time and stopping after
  /// [maxPages] so a server that misreports `total` can't loop.
  Future<Either<Failure, List<MyRecitationCollectionModel>>>
  getSpaceCollections(
    String spaceId, {
    int pageSize = 50,
    int maxPages = 20,
  }) async {
    try {
      final books = <MyRecitationCollectionModel>[];
      for (var i = 0; i < maxPages; i++) {
        final page = await remoteDatasource.fetchCollections(
          skip: books.length,
          limit: pageSize,
          owner: SpaceChantBookOwner(spaceId),
        );
        books.addAll(page.collections);
        if (page.collections.isEmpty || books.length >= page.total) break;
      }
      return Right(books);
    } catch (e) {
      return Left(
        ExceptionMapper.map(e, context: 'Failed to load space chant books'),
      );
    }
  }

  /// [manage]: a space admin's view, see
  /// [MyRecitationCollectionsRemoteDatasource.getCollectionDetail].
  Future<Either<Failure, MyRecitationCollectionDetailModel>>
  getCollectionDetail(String collectionId, {bool manage = false}) async {
    try {
      final result = await remoteDatasource.getCollectionDetail(
        collectionId,
        manage: manage,
      );
      return Right(result);
    } catch (e) {
      return Left(ExceptionMapper.map(e, context: 'Failed to load collection'));
    }
  }

  Future<Either<Failure, void>> deleteCollection(String collectionId) async {
    try {
      await remoteDatasource.deleteCollection(collectionId);
      return const Right(null);
    } catch (e) {
      return Left(
        ExceptionMapper.map(e, context: 'Failed to delete collection'),
      );
    }
  }

  Future<Either<Failure, MyRecitationCollectionModel>> updateCollection({
    required String collectionId,
    required String name,
    String? imgUrl,
  }) async {
    try {
      final result = await remoteDatasource.updateCollection(
        collectionId: collectionId,
        request: UpdateMyRecitationCollectionRequest(
          name: name,
          imgUrl: imgUrl,
        ),
      );
      return Right(result);
    } catch (e) {
      return Left(
        ExceptionMapper.map(e, context: 'Failed to update collection'),
      );
    }
  }

  /// Changes who can see the book. Space admins (OWNER, ADMIN) only for a
  /// space book; others get a 403.
  Future<Either<Failure, MyRecitationCollectionModel>> updateCollectionStatus({
    required String collectionId,
    required ChantBookStatus status,
  }) async {
    try {
      final result = await remoteDatasource.updateCollection(
        collectionId: collectionId,
        request: UpdateMyRecitationCollectionRequest(status: status),
      );
      return Right(result);
    } catch (e) {
      return Left(
        ExceptionMapper.map(e, context: 'Failed to change who can see it'),
      );
    }
  }

  /// Sets a space book's chant order in one call (see
  /// [MyRecitationCollectionsRemoteDatasource.reorderCollectionItems]).
  Future<Either<Failure, MyRecitationCollectionDetailModel>>
  reorderCollectionItems({
    required String collectionId,
    required List<String> itemIds,
  }) async {
    try {
      final result = await remoteDatasource.reorderCollectionItems(
        collectionId: collectionId,
        itemIds: itemIds,
      );
      return Right(result);
    } catch (e) {
      return Left(ExceptionMapper.map(e, context: 'Failed to reorder chants'));
    }
  }

  /// Replaces a chant's recordings, in order (see
  /// [MyRecitationCollectionsRemoteDatasource.setCollectionItemAudio]).
  Future<Either<Failure, MyRecitationCollectionDetailModel>>
  setCollectionItemAudio({
    required String collectionId,
    required String itemId,
    required List<String> assetIds,
  }) async {
    try {
      final result = await remoteDatasource.setCollectionItemAudio(
        collectionId: collectionId,
        itemId: itemId,
        assetIds: assetIds,
      );
      return Right(result);
    } catch (e) {
      return Left(
        ExceptionMapper.map(e, context: 'Failed to save the chant\'s audio'),
      );
    }
  }

  /// A fresh link to recording [assetId] in book [collectionId]: the
  /// links in a book expire. Reads the book as everyone sees it, or in its
  /// admins' view when that hides it (a draft). Throws when the book can't
  /// be read or no longer offers the recording.
  Future<String> freshAudioUrl({
    required String collectionId,
    required String assetId,
  }) async {
    MyRecitationCollectionDetailModel detail;
    try {
      detail = await remoteDatasource.getCollectionDetail(collectionId);
    } catch (_) {
      detail = await remoteDatasource.getCollectionDetail(
        collectionId,
        manage: true,
      );
    }
    for (final item in detail.items) {
      for (final audio in item.audio) {
        if (audio.id == assetId) return audio.url;
      }
    }
    throw StateError('Recording $assetId is no longer in $collectionId');
  }

  Future<Either<Failure, void>> deleteCollectionItem({
    required String collectionId,
    required String itemId,
  }) async {
    try {
      await remoteDatasource.deleteCollectionItem(
        collectionId: collectionId,
        itemId: itemId,
      );
      return const Right(null);
    } catch (e) {
      return Left(
        ExceptionMapper.map(
          e,
          context: 'Failed to remove chant from collection',
        ),
      );
    }
  }

  Future<Either<Failure, MyRecitationCollectionItemModel>>
  updateCollectionItemDisplayOrder({
    required String collectionId,
    required String itemId,
    required double displayOrder,
  }) async {
    try {
      final result = await remoteDatasource.updateCollectionItemDisplayOrder(
        collectionId: collectionId,
        itemId: itemId,
        displayOrder: displayOrder,
      );
      return Right(result);
    } catch (e) {
      return Left(
        ExceptionMapper.map(
          e,
          context: 'Failed to reorder chant in collection',
        ),
      );
    }
  }

  Future<Either<Failure, AddMyRecitationCollectionItemsResponse>>
  addItemsToCollection({
    required String collectionId,
    required List<String> textIds,
  }) async {
    try {
      final result = await remoteDatasource.addItemsToCollection(
        collectionId: collectionId,
        textIds: textIds,
      );
      return Right(result);
    } catch (e) {
      return Left(
        ExceptionMapper.map(e, context: 'Failed to add chants to collection'),
      );
    }
  }

  Future<Either<Failure, Set<String>>> getTodayCompletions(
    String collectionId,
  ) async {
    try {
      final result = await remoteDatasource.getTodayCompletions(
        collectionId: collectionId,
      );
      return Right(result.completedChantIds);
    } catch (e) {
      return Left(
        ExceptionMapper.map(e, context: 'Failed to load completed recitations'),
      );
    }
  }

  Future<Either<Failure, void>> completeChant({
    required String collectionId,
    required String chantId,
  }) async {
    try {
      await remoteDatasource.completeChant(
        collectionId: collectionId,
        chantId: chantId,
      );
      return const Right(null);
    } catch (e) {
      return Left(
        ExceptionMapper.map(e, context: 'Failed to complete recitation'),
      );
    }
  }

  Future<Either<Failure, int>> getCompletionDaysCount(
    String collectionId,
  ) async {
    try {
      final result = await remoteDatasource.getCompletionDaysCount(
        collectionId: collectionId,
      );
      return Right(result.dayCount);
    } catch (e) {
      return Left(
        ExceptionMapper.map(e, context: 'Failed to load completion day count'),
      );
    }
  }

  /// Creates a collection (unless [existingCollectionId] is set), then adds
  /// [textIds] when non-empty.
  ///
  /// If the collection row is already persisted but adding chants fails, returns
  /// [PartialCollectionCreateFailure] so callers can retry items without creating
  /// a duplicate collection.
  ///
  /// On such a retry the row already exists and [name] / [imgUrl] are **not**
  /// written — there is no update call on this path — so callers must lock
  /// metadata edits once they hold a collection id. The row is read back so
  /// the returned model reflects the server and only missing chants are added.
  ///
  /// [owner] is who the new book belongs to. A space book is read back in
  /// its admin view, since a new one is a draft the public view hides.
  Future<Either<Failure, MyRecitationCollectionModel>>
  createCollectionWithItems({
    required String name,
    required String imgUrl,
    required List<String> textIds,
    String? existingCollectionId,
    ChantBookOwner owner = ChantBookOwner.me,
  }) async {
    final MyRecitationCollectionModel collection;
    var idsToAdd = textIds;
    final spaceId = owner is SpaceChantBookOwner ? owner.spaceId : null;

    final existingId = existingCollectionId?.trim();
    if (existingId != null && existingId.isNotEmpty) {
      final detailResult = await getCollectionDetail(
        existingId,
        manage: spaceId != null,
      );
      collection = detailResult.fold(
        // Detail unavailable: keep the id so the retry still targets the
        // persisted row rather than creating another one.
        (_) => MyRecitationCollectionModel(
          id: existingId,
          name: name,
          imgUrl: imgUrl,
          spaceId: spaceId,
        ),
        (detail) => MyRecitationCollectionModel(
          id: detail.id.isNotEmpty ? detail.id : existingId,
          name: detail.name,
          imgUrl: detail.imgUrl,
          createdAt: detail.createdAt,
          updatedAt: detail.updatedAt,
          spaceId: detail.spaceId ?? spaceId,
          status: detail.status,
        ),
      );
      final alreadyPresent = detailResult.fold<Set<String>?>(
        (_) => null,
        (detail) => detail.items.map((item) => item.textId).toSet(),
      );
      if (alreadyPresent != null) {
        idsToAdd = textIds.where((id) => !alreadyPresent.contains(id)).toList();
      }
    } else {
      final createResult = await createCollection(
        name: name,
        imgUrl: imgUrl,
        owner: owner,
      );
      final created = createResult.fold<MyRecitationCollectionModel?>(
        (_) => null,
        (c) => c,
      );
      if (created == null) {
        return createResult;
      }
      collection = created;
    }

    if (idsToAdd.isEmpty) return Right(collection);
    if (collection.id.isEmpty) {
      return const Left(
        ServerFailure('Failed to create collection: missing collection id'),
      );
    }

    final addResult = await addItemsToCollection(
      collectionId: collection.id,
      textIds: idsToAdd,
    );
    return addResult.fold(
      (failure) => Left(
        PartialCollectionCreateFailure(
          'Collection was created but chants could not be added: '
          '${failure.message}',
          collectionId: collection.id,
        ),
      ),
      (_) => Right(collection),
    );
  }
}
