import 'package:flutter/material.dart';
import 'package:flutter_pecha/core/extensions/context_ext.dart';
import 'package:flutter_pecha/features/auth/presentation/providers/state_providers.dart';
import 'package:flutter_pecha/features/auth/presentation/widgets/login_drawer.dart';
import 'package:flutter_pecha/features/connect/presentation/providers/connect_post_likers_provider.dart';
import 'package:flutter_pecha/features/home/presentation/widgets/likers_sheet_view.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// People who liked a Connect post.
class ConnectPostLikersSheet extends ConsumerWidget {
  const ConnectPostLikersSheet({
    super.key,
    required this.postId,
    required this.likeCount,
  });

  final String postId;

  /// The count the post shows, used until the server's own arrives.
  final int likeCount;

  /// Opens the list, or the login drawer for guests.
  static Future<void> show(
    BuildContext context,
    WidgetRef ref, {
    required String postId,
    required int likeCount,
    bool useRootNavigator = false,
  }) {
    final authState = ref.read(authProvider);
    if (authState.isGuest || !authState.isLoggedIn) {
      return LoginDrawer.show(
        context,
        ref,
        useRootNavigator: useRootNavigator,
        feature: 'post_likers',
      );
    }

    return LikersSheetView.show(
      context,
      useRootNavigator: useRootNavigator,
      builder:
          (_) => ConnectPostLikersSheet(postId: postId, likeCount: likeCount),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(connectPostLikersProvider(postId));
    final total = state.total ?? likeCount;

    return LikersSheetView(
      title:
          total > 0
              ? context.l10n.verse_likes_title(total)
              : context.l10n.likes_title,
      likers: [
        for (final liker in state.likers)
          (name: liker.user.displayName, avatarUrl: liker.user.avatarUrl),
      ],
      isLoading: state.isLoading,
      error: state.error,
      onLoadMore:
          () => ref.read(connectPostLikersProvider(postId).notifier).loadMore(),
    );
  }
}
