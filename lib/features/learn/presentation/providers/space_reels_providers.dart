import 'package:flutter_pecha/core/error/exception_mapper.dart';
import 'package:flutter_pecha/core/utils/app_logger.dart';
import 'package:flutter_pecha/features/auth/presentation/providers/state_providers.dart';
import 'package:flutter_pecha/features/learn/data/datasource/reels_remote_datasource.dart';
import 'package:flutter_pecha/features/learn/domain/entities/reel.dart';
import 'package:flutter_pecha/features/learn/presentation/providers/reel_actions.dart';
import 'package:flutter_pecha/features/learn/presentation/providers/reels_providers.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class SpaceReelsState {
  const SpaceReelsState({
    this.reels = const [],
    this.nextSkip = 0,
    this.hasMore = false,
    this.isLoading = false,
    this.isLoadingMore = false,
    this.hasLoaded = false,
    this.error,
    this.loadMoreFailed = false,
  });

  final List<Reel> reels;
  final int nextSkip;
  final bool hasMore;
  final bool isLoading;
  final bool isLoadingMore;

  /// A first page has arrived (or failed), so an empty [reels] is final.
  final bool hasLoaded;

  /// The first page's failure message.
  final Object? error;

  /// The last next-page request failed; the grid's end offers a retry.
  final bool loadMoreFailed;

  SpaceReelsState copyWith({
    List<Reel>? reels,
    int? nextSkip,
    bool? hasMore,
    bool? isLoading,
    bool? isLoadingMore,
    bool? hasLoaded,
    Object? error,
    bool clearError = false,
    bool? loadMoreFailed,
  }) {
    return SpaceReelsState(
      reels: reels ?? this.reels,
      nextSkip: nextSkip ?? this.nextSkip,
      hasMore: hasMore ?? this.hasMore,
      isLoading: isLoading ?? this.isLoading,
      isLoadingMore: isLoadingMore ?? this.isLoadingMore,
      hasLoaded: hasLoaded ?? this.hasLoaded,
      error: clearError ? null : (error ?? this.error),
      loadMoreFailed: loadMoreFailed ?? this.loadMoreFailed,
    );
  }
}

/// A space's published reels, newest first, for its profile's Learn tab and
/// the viewer opened from it. Paged with skip/limit. Likes, saves and joins
/// made anywhere reach it through [ReelActions].
class SpaceReelsNotifier extends StateNotifier<SpaceReelsState> {
  SpaceReelsNotifier({
    required this.spaceId,
    required ReelsRemoteDatasource datasource,
  }) : _datasource = datasource,
       super(const SpaceReelsState());

  final String spaceId;
  final ReelsRemoteDatasource _datasource;
  final _logger = AppLogger('SpaceReelsNotifier');

  /// Three rows of the grid.
  static const pageSize = 21;

  /// Bumped by every [refresh], so a page requested before it is dropped.
  int _generation = 0;

  Future<void> ensureLoaded() async {
    if (state.hasLoaded || state.isLoading) return;
    await refresh();
  }

  Future<void> refresh() async {
    final generation = ++_generation;
    state = state.copyWith(
      isLoading: true,
      isLoadingMore: false,
      clearError: true,
    );
    try {
      final page = await _datasource.fetchSpaceReels(spaceId, limit: pageSize);
      if (!mounted || generation != _generation) return;
      state = SpaceReelsState(
        reels: _dedupe(page.reels),
        nextSkip: page.nextSkip,
        hasMore: page.hasMore,
        hasLoaded: true,
      );
    } catch (e) {
      _logger.error('Failed to load the reels of $spaceId', e);
      if (!mounted || generation != _generation) return;
      state = state.copyWith(
        isLoading: false,
        hasLoaded: true,
        error: ExceptionMapper.map(e),
      );
    }
  }

  Future<void> loadMore() async {
    if (!state.hasMore || state.isLoadingMore || state.isLoading) return;
    final generation = _generation;
    state = state.copyWith(isLoadingMore: true, loadMoreFailed: false);
    try {
      final page = await _datasource.fetchSpaceReels(
        spaceId,
        skip: state.nextSkip,
        limit: pageSize,
      );
      if (!mounted || generation != _generation) return;
      state = state.copyWith(
        reels: _dedupe([...state.reels, ...page.reels]),
        nextSkip: page.nextSkip,
        hasMore: page.hasMore,
        isLoadingMore: false,
      );
    } catch (e) {
      _logger.error('Failed to load more reels of $spaceId', e);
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

  /// Applies [update] to the space on every reel (join state).
  void updateSpace(String spaceId, ReelSpace Function(ReelSpace s) update) {
    if (spaceId != this.spaceId || state.reels.isEmpty) return;
    state = state.copyWith(
      reels: [for (final r in state.reels) r.copyWith(space: update(r.space))],
    );
  }

  static List<Reel> _dedupe(List<Reel> reels) {
    final seen = <String>{};
    return [
      for (final r in reels)
        if (seen.add(r.id)) r,
    ];
  }
}

/// Lives while the profile's Learn tab or its viewer is open.
final spaceReelsProvider = StateNotifierProvider.autoDispose
    .family<SpaceReelsNotifier, SpaceReelsState, String>((ref, spaceId) {
      final notifier = SpaceReelsNotifier(
        spaceId: spaceId,
        datasource: ref.watch(reelsRemoteDatasourceProvider),
      );
      final actions = ref.watch(reelActionsProvider)..attach(notifier);
      ref.onDispose(() => actions.detach(notifier));
      // Likes and saves are the viewer's own: another account starts over.
      ref.listen(
        authProvider.select((a) => (a.isLoggedIn, a.isGuest, a.isGuestAccount)),
        (_, _) => notifier.refresh(),
      );
      return notifier;
    });
