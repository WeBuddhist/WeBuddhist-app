import 'package:flutter_pecha/features/connect/domain/entities/connect_post_liker.dart';
import 'package:flutter_pecha/features/connect/presentation/providers/connect_post_like_actions.dart';
import 'package:flutter_pecha/features/connect/presentation/providers/connect_providers.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class ConnectPostLikersState {
  final List<ConnectPostLiker> likers;
  final bool isLoading;
  final bool hasMore;
  final String? error;

  /// The server's count; null until the first page arrives.
  final int? total;

  const ConnectPostLikersState({
    this.likers = const [],
    this.isLoading = false,
    this.hasMore = true,
    this.error,
    this.total,
  });
}

class ConnectPostLikersNotifier extends StateNotifier<ConnectPostLikersState> {
  ConnectPostLikersNotifier({required this.ref, required this.postId})
    : super(const ConnectPostLikersState()) {
    loadMore();
  }

  final Ref ref;
  final String postId;
  static const int _limit = 20;
  int _skip = 0;

  /// Loads the first page, then the next one on each call.
  Future<void> loadMore() async {
    if (state.isLoading || !state.hasMore) return;

    state = ConnectPostLikersState(
      likers: state.likers,
      total: state.total,
      isLoading: true,
    );

    // The shown count may already include a like still being sent; a list
    // fetched before it lands would lack that person.
    final pending = ref
        .read(connectPostLikeActionsProvider)
        .pendingLike(postId);
    if (pending != null) {
      await pending.result.then((_) {}, onError: (Object _) {});
      if (!mounted) return;
    }

    final result = await ref
        .read(connectRepositoryProvider)
        .getPostLikers(postId: postId, skip: _skip, limit: _limit);
    if (!mounted) return;

    result.fold(
      (failure) {
        state = ConnectPostLikersState(
          likers: state.likers,
          total: state.total,
          error: failure.message,
        );
      },
      (page) {
        _skip += page.likers.length;
        final seen = state.likers.map((liker) => liker.userId).toSet();
        final fresh = page.likers.where(
          (liker) => !seen.contains(liker.userId),
        );
        state = ConnectPostLikersState(
          likers: [...state.likers, ...fresh],
          hasMore: page.hasMore && page.likers.isNotEmpty,
          total: page.total,
        );
      },
    );
  }
}

final connectPostLikersProvider = StateNotifierProvider.autoDispose
    .family<ConnectPostLikersNotifier, ConnectPostLikersState, String>((
      ref,
      postId,
    ) {
      return ConnectPostLikersNotifier(ref: ref, postId: postId);
    });
