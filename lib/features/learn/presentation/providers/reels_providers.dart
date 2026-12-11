import 'package:dio/dio.dart';
import 'package:flutter_pecha/core/config/locale/locale_notifier.dart';
import 'package:flutter_pecha/core/di/core_providers.dart';
import 'package:flutter_pecha/core/error/exception_mapper.dart';
import 'package:flutter_pecha/core/utils/app_logger.dart';
import 'package:flutter_pecha/env.dart';
import 'package:flutter_pecha/features/auth/presentation/providers/state_providers.dart';
import 'package:flutter_pecha/features/learn/data/datasource/reels_remote_datasource.dart';
import 'package:flutter_pecha/features/learn/domain/entities/reel.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// The client for reel routes: the main client, or a copy aimed at
/// `REELS_API_BASE_URL` (the local mock) with the same interceptors, so auth,
/// errors and logging behave the same.
final reelsDioProvider = Provider<Dio>((ref) {
  final override = Env.reelsApiBaseUrl;
  final main = ref.watch(dioProvider);
  if (override == null) return main;
  final dio = Dio(main.options.copyWith(baseUrl: override));
  dio.interceptors.addAll(main.interceptors);
  return dio;
});

final reelsRemoteDatasourceProvider = Provider<ReelsRemoteDatasource>((ref) {
  return ReelsRemoteDatasource(dio: ref.watch(reelsDioProvider));
});

/// The feed the Learn tab shows.
final reelFeedTabProvider = StateProvider<ReelFeedTab>(
  (ref) => ReelFeedTab.forYou,
);

/// Whether the signed-in (non-guest) user is watching. Guests can watch but
/// every interaction asks them to sign in.
final reelViewerSignedInProvider = Provider<bool>((ref) {
  return ref.watch(authProvider.select((a) => a.isLoggedIn && !a.isGuest));
});

/// Whether the viewer may comment: signed in with a full account. A guest
/// account is asked to sign in like any guest; the server would take its
/// comment, so this check is the app's.
final reelViewerCanCommentProvider = Provider<bool>((ref) {
  return ref.watch(authProvider.select((a) => a.hasFullAccount));
});

class ReelFeedState {
  const ReelFeedState({
    this.reels = const [],
    this.nextCursor,
    this.isLoading = false,
    this.isLoadingMore = false,
    this.hasLoaded = false,
    this.error,
    this.loadMoreFailed = false,
    this.currentIndex = 0,
  });

  final List<Reel> reels;
  final String? nextCursor;
  final bool isLoading;
  final bool isLoadingMore;

  /// A first page has arrived, so an empty [reels] means the feed is empty.
  final bool hasLoaded;

  /// The last load's failure message, for the error view.
  final String? error;

  /// The last next-page request failed; the end of the feed offers a retry.
  final bool loadMoreFailed;

  /// The reel on screen, kept so returning to the tab resumes there.
  final int currentIndex;

  bool get hasMore => nextCursor != null;

  ReelFeedState copyWith({
    List<Reel>? reels,
    String? nextCursor,
    bool clearCursor = false,
    bool? isLoading,
    bool? isLoadingMore,
    bool? hasLoaded,
    String? error,
    bool clearError = false,
    bool? loadMoreFailed,
    int? currentIndex,
  }) {
    return ReelFeedState(
      reels: reels ?? this.reels,
      nextCursor: clearCursor ? null : (nextCursor ?? this.nextCursor),
      isLoading: isLoading ?? this.isLoading,
      isLoadingMore: isLoadingMore ?? this.isLoadingMore,
      hasLoaded: hasLoaded ?? this.hasLoaded,
      error: clearError ? null : (error ?? this.error),
      loadMoreFailed: loadMoreFailed ?? this.loadMoreFailed,
      currentIndex: currentIndex ?? this.currentIndex,
    );
  }
}

/// One Learn feed. Pages with the server's cursor and loads the next page
/// when [prefetchRemaining] reels are left. Kept for the app's lifetime so
/// leaving and returning to the tab resumes in place; signing in or out
/// starts it over (likes, saves and Following are the user's), with For you
/// opening on the reel that was on screen.
class ReelFeedNotifier extends StateNotifier<ReelFeedState> {
  ReelFeedNotifier({
    required this.tab,
    required ReelsRemoteDatasource datasource,
    required String Function() translationLanguage,
  }) : _datasource = datasource,
       _translationLanguage = translationLanguage,
       super(const ReelFeedState());

  final ReelFeedTab tab;
  final ReelsRemoteDatasource _datasource;
  final String Function() _translationLanguage;
  final _logger = AppLogger('ReelFeedNotifier');

  static const pageSize = 10;
  static const prefetchRemaining = 3;

  /// Pages in a row that may add nothing (only repeats, or reels the parser
  /// skips) before [loadMore] stops and leaves a retry.
  static const maxEmptyPages = 5;

  /// Bumped by every [refresh], so a page requested before it is dropped.
  int _generation = 0;

  /// The reel to open on after [restartForViewer], until a page has loaded.
  String? _resumeAt;

  /// Loads the first page unless one is already here or on its way.
  Future<void> ensureLoaded({String? startPostId}) async {
    if (state.hasLoaded || state.isLoading) return;
    await refresh(startPostId: startPostId);
  }

  /// The viewer signed in or out, or picked another content language:
  /// everything here was the other viewer's (likes, saves, Following) or in
  /// the other language (captions), so the feed starts over. For you then opens
  /// on the reel that was on screen, so a guest who signed in to like a reel
  /// comes back to it. Following has no such start (`start_post_id` is For
  /// you's only).
  void restartForViewer() {
    if (!mounted) return;
    _generation++;
    if (tab == ReelFeedTab.forYou) {
      // Sign-in changes the account in more than one step; a restart of an
      // already empty feed keeps the reel the first one noted.
      final current = state.reels.elementAtOrNull(state.currentIndex)?.id;
      _resumeAt = current ?? _resumeAt;
    }
    state = const ReelFeedState();
  }

  /// Starts the feed over (a new For you session on the server).
  Future<void> refresh({String? startPostId}) async {
    final generation = ++_generation;
    state = state.copyWith(
      isLoading: true,
      isLoadingMore: false,
      clearError: true,
    );
    try {
      final page = await _datasource.fetchFeed(
        tab: tab,
        limit: pageSize,
        startPostId: startPostId ?? _resumeAt,
        translationLanguage: _translationLanguage(),
      );
      if (!mounted || generation != _generation) return;
      var reels = _dedupe(page.reels);
      var cursor = page.nextCursor;
      // A first page with nothing to show (reels the parser skips) while the
      // server has more: look further before calling the feed empty, as
      // [loadMore] does. The empty screen has no pager to ask for more.
      for (
        var emptyPages = 1;
        reels.isEmpty && cursor != null && emptyPages < maxEmptyPages;
        emptyPages++
      ) {
        final next = await _datasource.fetchFeed(
          tab: tab,
          cursor: cursor,
          limit: pageSize,
          translationLanguage: _translationLanguage(),
        );
        if (!mounted || generation != _generation) return;
        reels = _dedupe(next.reels);
        cursor = next.nextCursor;
      }
      _resumeAt = null;
      state = ReelFeedState(reels: reels, nextCursor: cursor, hasLoaded: true);
    } catch (e) {
      _logger.error('Failed to load the ${tab.apiValue} feed', e);
      if (!mounted || generation != _generation) return;
      state = state.copyWith(
        isLoading: false,
        hasLoaded: true,
        error: ExceptionMapper.map(e).message,
      );
    }
  }

  /// Called as the visible reel changes.
  void setCurrentIndex(int index) {
    if (index == state.currentIndex) return;
    state = state.copyWith(currentIndex: index);
    if (state.reels.length - index <= prefetchRemaining) {
      loadMore();
    }
  }

  /// Loads the next page. A page that adds no reel while the server has
  /// more is followed by the next one: nothing else would ask for it once
  /// the viewer is on the loading page, which would spin for good. After
  /// [maxEmptyPages] of those it stops with a retry instead.
  Future<void> loadMore() async {
    var cursor = state.nextCursor;
    if (cursor == null || state.isLoadingMore || state.isLoading) return;
    final generation = _generation;
    state = state.copyWith(isLoadingMore: true, loadMoreFailed: false);
    try {
      for (var emptyPages = 0; cursor != null;) {
        final page = await _datasource.fetchFeed(
          tab: tab,
          cursor: cursor,
          limit: pageSize,
          translationLanguage: _translationLanguage(),
        );
        // A refresh started over meanwhile: this page is the old session's.
        if (!mounted || generation != _generation) return;
        final reels = _dedupe([...state.reels, ...page.reels]);
        final added = reels.length > state.reels.length;
        cursor = page.nextCursor;
        final gaveUp =
            !added && cursor != null && ++emptyPages >= maxEmptyPages;
        final done = added || cursor == null || gaveUp;
        // The cursor is kept either way, so a retry goes on from here.
        state = state.copyWith(
          reels: reels,
          nextCursor: cursor,
          clearCursor: cursor == null,
          isLoadingMore: !done,
          loadMoreFailed: gaveUp,
        );
        if (done) return;
      }
    } catch (e) {
      _logger.error('Failed to load more of the ${tab.apiValue} feed', e);
      if (mounted && generation == _generation) {
        state = state.copyWith(isLoadingMore: false, loadMoreFailed: true);
      }
    }
  }

  /// Replaces the reel with [reelId] by `update(reel)`, if it's here.
  void updateReel(String reelId, Reel Function(Reel reel) update) {
    final index = state.reels.indexWhere((r) => r.id == reelId);
    if (index < 0) return;
    final reels = [...state.reels]..[index] = update(state.reels[index]);
    state = state.copyWith(reels: reels);
  }

  /// Applies [update] to every reel from [spaceId] (join state).
  void updateSpace(String spaceId, ReelSpace Function(ReelSpace s) update) {
    if (!state.reels.any((r) => r.space.id == spaceId)) return;
    state = state.copyWith(
      reels: [
        for (final r in state.reels)
          r.space.id == spaceId ? r.copyWith(space: update(r.space)) : r,
      ],
    );
  }

  /// Takes a reel out (not interested); returns where it was, or -1.
  int removeReel(String reelId) {
    final index = state.reels.indexWhere((r) => r.id == reelId);
    if (index < 0) return -1;
    final reels = [...state.reels]..removeAt(index);
    // Reels after it move up one, so the one on screen keeps its place.
    final current =
        index < state.currentIndex
            ? state.currentIndex - 1
            : state.currentIndex;
    state = state.copyWith(
      reels: reels,
      currentIndex: current.clamp(0, reels.isEmpty ? 0 : reels.length - 1),
    );
    return index;
  }

  /// Puts a removed reel back (undo).
  void restoreReel(Reel reel, int index) {
    if (state.reels.any((r) => r.id == reel.id)) return;
    final at = index.clamp(0, state.reels.length);
    final reels = [...state.reels]..insert(at, reel);
    state = state.copyWith(
      reels: reels,
      currentIndex:
          at < state.currentIndex ? state.currentIndex + 1 : state.currentIndex,
    );
  }

  /// The server may repeat a reel when its ranking falls back; show it once.
  static List<Reel> _dedupe(List<Reel> reels) {
    final seen = <String>{};
    return [
      for (final r in reels)
        if (seen.add(r.id)) r,
    ];
  }
}

final reelFeedProvider =
    StateNotifierProvider.family<ReelFeedNotifier, ReelFeedState, ReelFeedTab>((
      ref,
      tab,
    ) {
      final notifier = ReelFeedNotifier(
        tab: tab,
        datasource: ref.watch(reelsRemoteDatasourceProvider),
        translationLanguage: () => ref.read(contentLanguageProvider),
      );
      // Another account gets a fresh feed: its own likes, saves and
      // Following. A guest account signing in to an existing account stays
      // signed in, so the guest-account flag is part of the identity too.
      ref.listen(
        authProvider.select((a) => (a.isLoggedIn, a.isGuest, a.isGuestAccount)),
        (_, _) => notifier.restartForViewer(),
      );
      // Captions come translated into the content language, and loaded reels
      // keep the one they were asked in: a new language starts the feed over.
      ref.listen(contentLanguageProvider, (previous, next) {
        if (previous != next) notifier.restartForViewer();
      });
      return notifier;
    });

/// Opt-in, on this device: move to the next reel when a video ends or a
/// carousel's last slide has shown.
final reelAutoAdvanceProvider =
    StateNotifierProvider<ReelAutoAdvanceNotifier, bool>(
      (ref) => ReelAutoAdvanceNotifier(),
    );

class ReelAutoAdvanceNotifier extends StateNotifier<bool> {
  ReelAutoAdvanceNotifier() : super(false) {
    _load();
  }

  static const _key = 'learn_auto_advance';

  Future<void> _load() async {
    final prefs = await SharedPreferences.getInstance();
    if (mounted) state = prefs.getBool(_key) ?? false;
  }

  Future<void> set(bool value) async {
    state = value;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_key, value);
  }
}
