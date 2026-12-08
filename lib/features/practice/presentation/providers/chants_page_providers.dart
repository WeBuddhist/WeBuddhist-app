import 'dart:async';

import 'package:flutter_pecha/core/config/locale/locale_notifier.dart';
import 'package:flutter_pecha/core/di/core_providers.dart';
import 'package:flutter_pecha/core/error/failures.dart';
import 'package:flutter_pecha/features/auth/presentation/providers/state_providers.dart';
import 'package:flutter_pecha/features/group_profile/presentation/providers/group_profile_providers.dart';
import 'package:flutter_pecha/features/library/presentation/providers/library_providers.dart';
import 'package:flutter_pecha/features/practice/data/datasource/space_chant_books_remote_datasource.dart';
import 'package:flutter_pecha/features/practice/data/datasource/text_requests_remote_datasource.dart';
import 'package:flutter_pecha/features/practice/data/models/chant_book_owner.dart';
import 'package:flutter_pecha/features/practice/data/models/my_recitation_collection_models.dart';
import 'package:flutter_pecha/features/practice/data/models/space_chant_book_admin_models.dart';
import 'package:flutter_pecha/features/practice/data/repositories/chants_page_repository_impl.dart';
import 'package:flutter_pecha/features/practice/domain/entities/chant_book.dart';
import 'package:flutter_pecha/features/practice/domain/entities/space_chant.dart';
import 'package:flutter_pecha/features/practice/domain/repositories/chants_page_repository.dart';
import 'package:flutter_pecha/features/practice/presentation/providers/my_recitation_collections_providers.dart';
import 'package:flutter_pecha/features/practice/presentation/providers/practice_recitations_paginated_provider.dart';
import 'package:flutter_pecha/features/practice/presentation/providers/space_chant_book_admin_providers.dart';
import 'package:flutter_pecha/features/practice/presentation/utils/chants_page_sections.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:fpdart/fpdart.dart';

final chantsPageRepositoryProvider = Provider<ChantsPageRepository>((ref) {
  final dio = ref.watch(dioProvider);
  return ChantsPageRepositoryImpl(
    collections: ref.watch(myRecitationCollectionsRemoteDatasourceProvider),
    spaces: SpaceChantBooksRemoteDatasource(dio: dio),
    textRequests: TextRequestsRemoteDatasource(dio: dio),
    hasRecordings: ref.watch(libraryRepositoryProvider).hasChantRecordings,
  );
});

/// Chant books shown in a rail before "See all".
const int chantsPageRailLimit = 20;

/// First page of the user's chant books for the "My chantbooks" rail.
/// Guests and signed-out users have none, so nothing is requested.
///
/// Watches only the sign-in bits: `AuthState` has no `==`, so watching
/// the whole of it would reload the rail on every auth emission.
final myChantBooksProvider =
    FutureProvider.autoDispose<Either<Failure, ChantBooksPage>>((ref) {
      final (isLoggedIn, isGuest) = ref.watch(
        authProvider.select((auth) => (auth.isLoggedIn, auth.isGuest)),
      );
      if (isGuest || !isLoggedIn) {
        return const Right(ChantBooksPage.empty);
      }
      return ref
          .watch(chantsPageRepositoryProvider)
          .getMyChantBooks(limit: chantsPageRailLimit);
    });

/// How long loaded space books and chants outlive the last screen showing
/// them. Reading them is one feed read plus one detail read per book, so
/// leaving the Chants page and coming back should not repeat it. Pull to
/// refresh, a language change and a sign-in change still read again.
const Duration spaceChantsCacheTime = Duration(minutes: 5);

extension CacheSuccessFor on Ref<Object?> {
  /// Awaits [load], then keeps this provider for [duration] after nothing
  /// listens, only when it succeeded, so a failure is retried on the next
  /// visit. A success that [cacheIf] rejects (a partial one, say) is not
  /// kept either. The provider is held while [load] runs, so leaving
  /// mid-load does not throw the read away.
  Future<Either<Failure, T>> cacheSuccessFor<T>(
    Future<Either<Failure, T>> load,
    Duration duration, {
    bool Function(T value)? cacheIf,
  }) async {
    // Taken before the await: the ref may be rebuilt while it runs.
    final link = keepAlive();
    Timer? timer;
    onDispose(() => timer?.cancel());
    final result = await load;
    final keep = result.fold(
      (_) => false,
      (value) => cacheIf?.call(value) ?? true,
    );
    if (keep) {
      timer = Timer(duration, link.close);
    } else {
      link.close();
    }
    return result;
  }
}

/// The draft chant books in the spaces the user can edit, newest first:
/// only they see them, at the front of their spaces' books. None for
/// anyone else, and none when they can't be read.
final spaceDraftChantBooksProvider =
    FutureProvider.autoDispose<List<ChantBook>>((ref) async {
      final spaces = (await ref.watch(
        editableSpacesProvider.future,
      )).getOrElse((_) => const <ManagedSpaceModel>[]);
      // Each space's list at once, not one after another.
      final lists = await Future.wait([
        for (final space in spaces)
          ref.watch(spaceChantBooksForEditorsProvider(space.id).future),
      ]);
      final drafts = <(MyRecitationCollectionModel, ManagedSpaceModel)>[];
      for (var i = 0; i < spaces.length; i++) {
        final books = lists[i].getOrElse(
          (_) => const <MyRecitationCollectionModel>[],
        );
        for (final book in books) {
          if (book.status == ChantBookStatus.draft) {
            drafts.add((book, spaces[i]));
          }
        }
      }
      final never = DateTime.fromMillisecondsSinceEpoch(0);
      drafts.sort(
        (a, b) => (b.$1.createdAt ?? never).compareTo(a.$1.createdAt ?? never),
      );
      return [
        for (final (book, space) in drafts)
          ChantBook(
            id: book.id,
            name: book.name,
            source: ChantBookSource.space,
            imageUrl: book.imgUrl,
            chantCount: book.itemCount,
            audioItemCount: book.audioItemCount,
            subtitle: space.name.isEmpty ? null : space.name,
            groupId: space.id,
            groupAvatarUrl: space.avatarUrl,
            isJoinedSpace: true,
            isDraft: true,
          ),
      ];
    });

/// One space's published chant books, newest first, for the rail and
/// See all on its Practices tab ([SpaceChantBooks.all]: one space is
/// either joined or not, so its books are all in one of the two lists).
/// [SpaceChantBooks.isPartial] says a later page failed, for See all to
/// say so.
///
/// Its other practices come from `groupPracticesProvider`, and the two are
/// read again together ([spacePracticesEpochProvider]). Opening a book
/// reads this again on return (`openChantBook`).
final chantBooksOfSpaceProvider = FutureProvider.autoDispose
    .family<Either<Failure, SpaceChantBooks>, String>((ref, spaceId) async {
      ref.watch(authProvider.select((auth) => auth.isLoggedIn));
      ref.watch(spacePracticesEpochProvider(spaceId));
      final language = ref.watch(contentLanguageProvider);
      return ref
          .watch(chantsPageRepositoryProvider)
          .getSpaceChantBooks(language: language, spaceId: spaceId);
    });

/// Space chant books, split into the user's spaces and the rest, with the
/// drafts of spaces the user edits first. Re-read when sign-in changes or
/// the user joins or leaves a space, since both change which spaces count
/// as joined. A list cut short by a failed feed page
/// ([SpaceChantBooks.isPartial]) is shown but not kept.
///
/// The drafts load alongside the feed, which does not wait for them: the
/// books come with the drafts already read, and drafts that arrive later
/// (or change) read the books again. Without drafts nothing is re-read.
final spaceChantBooksProvider =
    FutureProvider.autoDispose<Either<Failure, SpaceChantBooks>>((ref) async {
      ref.watch(authProvider.select((auth) => auth.isLoggedIn));
      ref.watch(mySpaceMembershipEpochProvider);
      final language = ref.watch(contentLanguageProvider);
      final feed = ref.cacheSuccessFor(
        ref
            .watch(chantsPageRepositoryProvider)
            .getSpaceChantBooks(language: language),
        spaceChantsCacheTime,
        cacheIf: (books) => !books.isPartial,
      );

      var drafts = const <ChantBook>[];
      var returned = false;
      ref.listen<AsyncValue<List<ChantBook>>>(spaceDraftChantBooksProvider, (
        _,
        next,
      ) {
        final loaded = next.valueOrNull;
        if (loaded == null) return;
        if (!returned) {
          drafts = loaded;
        } else if (loaded.isNotEmpty || drafts.isNotEmpty) {
          ref.invalidateSelf();
        }
      }, fireImmediately: true);

      final books = await feed;
      returned = true;
      return books.map((books) => books.withDraftsFirst(drafts));
    });

/// Every chant inside the space chant books, split by joined space and by
/// audio, in all languages. Follows [spaceChantBooksProvider]; a failed
/// book list fails this too, so the page shows one error. A read that
/// lost some books ([SpaceChants.failedBookCount]) is shown but not kept,
/// so the next visit reads them again.
final allSpaceChantsProvider =
    FutureProvider.autoDispose<Either<Failure, SpaceChants>>((ref) async {
      final books = await ref.watch(spaceChantBooksProvider.future);
      return ref.cacheSuccessFor(
        books.fold(
          (failure) async => Left<Failure, SpaceChants>(failure),
          (books) =>
              ref.read(chantsPageRepositoryProvider).getSpaceChants(books),
        ),
        spaceChantsCacheTime,
        cacheIf: (chants) => chants.failedBookCount == 0,
      );
    });

/// The space chants in the Chants page language, as its language button
/// picks. Changing the language re-filters what is loaded; nothing is
/// read again. Chant books have no language and are not filtered.
final spaceChantsProvider =
    FutureProvider.autoDispose<Either<Failure, SpaceChants>>((ref) async {
      final language = ref.watch(practiceRecitationsLanguageProvider);
      final all = await ref.watch(allSpaceChantsProvider.future);
      return all.map((chants) => chants.inLanguage(language));
    });

/// Every page of the user's chant books, for the "My chant books" See-all
/// grid. Pagination shape as in `connect_post_comments_providers.dart`.
class MyChantBooksPagedState {
  const MyChantBooksPagedState({
    this.books = const [],
    this.isLoading = false,
    this.isLoadingMore = false,
    this.error,
    this.hasMore = true,
    this.skip = 0,
    this.total = 0,
  });

  final List<ChantBook> books;
  final bool isLoading;
  final bool isLoadingMore;
  final Failure? error;
  final bool hasMore;
  final int skip;
  final int total;

  MyChantBooksPagedState copyWith({
    List<ChantBook>? books,
    bool? isLoading,
    bool? isLoadingMore,
    Failure? error,
    bool? hasMore,
    int? skip,
    int? total,
    bool clearError = false,
  }) {
    return MyChantBooksPagedState(
      books: books ?? this.books,
      isLoading: isLoading ?? this.isLoading,
      isLoadingMore: isLoadingMore ?? this.isLoadingMore,
      error: clearError ? null : error ?? this.error,
      hasMore: hasMore ?? this.hasMore,
      skip: skip ?? this.skip,
      total: total ?? this.total,
    );
  }
}

class MyChantBooksPagedNotifier extends StateNotifier<MyChantBooksPagedState> {
  MyChantBooksPagedNotifier(this._repository)
    : super(const MyChantBooksPagedState()) {
    loadInitial();
  }

  final ChantsPageRepository _repository;
  static const int pageSize = 20;

  /// Bumped by each first-page load so an older page arriving late is
  /// dropped rather than appended.
  int _epoch = 0;

  Future<void> loadInitial() async {
    final epoch = ++_epoch;
    state = state.copyWith(isLoading: true, clearError: true);
    final result = await _repository.getMyChantBooks(limit: pageSize);
    if (!mounted || epoch != _epoch) return;
    state = result.fold(
      (failure) => state.copyWith(isLoading: false, error: failure),
      (page) => MyChantBooksPagedState(
        books: page.books,
        hasMore: page.hasMore,
        skip: page.books.length,
        total: page.total,
      ),
    );
  }

  Future<void> loadMore() async {
    if (state.isLoading || state.isLoadingMore || !state.hasMore) return;
    final epoch = _epoch;
    state = state.copyWith(isLoadingMore: true, clearError: true);
    final result = await _repository.getMyChantBooks(
      skip: state.skip,
      limit: pageSize,
    );
    if (!mounted || epoch != _epoch) return;
    state = result.fold(
      (failure) => state.copyWith(isLoadingMore: false, error: failure),
      (page) {
        final seen = state.books.map((b) => b.id).toSet();
        final fresh = page.books.where((b) => seen.add(b.id)).toList();
        final skip = state.skip + page.books.length;
        return state.copyWith(
          books: [...state.books, ...fresh],
          isLoadingMore: false,
          skip: skip,
          total: page.total,
          // An empty page ends paging even if total says otherwise.
          hasMore: page.books.isNotEmpty && skip < page.total,
        );
      },
    );
  }

  Future<void> refresh() => loadInitial();
}

final myChantBooksPagedProvider =
    StateNotifierProvider.autoDispose<
      MyChantBooksPagedNotifier,
      MyChantBooksPagedState
    >(
      (ref) =>
          MyChantBooksPagedNotifier(ref.watch(chantsPageRepositoryProvider)),
    );

/// Chant books matching a search: the user's own (searched on the server),
/// then books from their spaces, then other spaces (matched against the
/// already-loaded feed). A book found twice is listed once.
final chantBookSearchProvider = FutureProvider.autoDispose
    .family<Either<Failure, List<ChantBook>>, String>((ref, query) async {
      final trimmed = query.trim();
      if (trimmed.length < chantsSearchMinQueryLength) return const Right([]);

      final auth = ref.read(authProvider);
      final signedIn = auth.isLoggedIn && !auth.isGuest;
      const noBooks = Right<Failure, ChantBooksPage>(ChantBooksPage.empty);
      // 50 is the endpoint's largest page.
      final mineFuture = signedIn
          ? ref
                .read(chantsPageRepositoryProvider)
                .getMyChantBooks(search: trimmed, limit: 50)
          : Future.value(noBooks);
      final spaces = await ref.watch(spaceChantBooksProvider.future);
      final mine = await mineFuture;

      final myBooks = mine.fold((_) => const <ChantBook>[], (p) => p.books);
      final space = spaces.getOrElse((_) => SpaceChantBooks.empty);
      final seen = <String>{};
      List<ChantBook> match(List<ChantBook> books) => matchChantBooks(
        books,
        trimmed,
        name: (b) => b.name,
        subtitle: (b) => b.subtitle,
      );
      final books = [
        ...myBooks,
        ...match(space.yours),
        ...match(space.others),
      ].where((b) => seen.add('${b.source.name}:${b.id}')).toList();
      // What one source found is shown even if the other failed; with
      // nothing found, a failure is reported, so search can offer a retry
      // instead of "Can't find".
      if (books.isEmpty) {
        final failure =
            mine.getLeft().toNullable() ?? spaces.getLeft().toNullable();
        if (failure != null) return Left(failure);
      }
      return Right(books);
    });
