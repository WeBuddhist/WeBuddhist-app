import 'package:flutter/material.dart';
import 'package:flutter_pecha/core/extensions/context_ext.dart';
import 'package:flutter_pecha/features/home/presentation/providers/verse_of_day_engagement_providers.dart';
import 'package:flutter_pecha/features/home/presentation/widgets/likers_sheet_view.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// People who liked the verse of the day.
class VerseLikersSheet extends ConsumerWidget {
  const VerseLikersSheet({super.key, required this.verseId});

  final String verseId;

  static Future<void> show(BuildContext context, {required String verseId}) {
    return LikersSheetView.show(
      context,
      builder: (_) => VerseLikersSheet(verseId: verseId),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(verseOfDayLikersProvider(verseId));
    final likeCount = ref.watch(
      verseOfDayLikesProvider(verseId).select((s) => s.likeCount),
    );

    return LikersSheetView(
      title:
          likeCount > 0
              ? context.l10n.verse_likes_title(likeCount)
              : context.l10n.likes_title,
      likers: [
        for (final liker in state.likers)
          (name: liker.user.displayName, avatarUrl: liker.user.avatarUrl),
      ],
      isLoading: state.isLoading,
      error: state.error,
      onLoadMore:
          () => ref.read(verseOfDayLikersProvider(verseId).notifier).loadMore(),
    );
  }
}
