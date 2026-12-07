import 'package:flutter/material.dart';
import 'package:flutter_pecha/core/constants/app_assets.dart';
import 'package:flutter_pecha/core/extensions/context_ext.dart';
import 'package:flutter_pecha/core/theme/app_colors.dart';
import 'package:flutter_pecha/core/widgets/cached_network_image_widget.dart';
import 'package:flutter_pecha/core/widgets/dashed_rounded_border_painter.dart';
import 'package:flutter_pecha/features/group_profile/presentation/widgets/group_profile_nested_tab_scroll_view.dart';
import 'package:flutter_pecha/features/practice/data/models/chant_book_owner.dart';
import 'package:flutter_pecha/features/practice/data/models/my_recitation_collection_models.dart';
import 'package:flutter_pecha/features/practice/presentation/providers/space_chant_book_admin_providers.dart';
import 'package:flutter_pecha/features/space_practices/presentation/space_practice_actions.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// The Practices tab as a space's admins see it (Figma 04a): the space's
/// draft chant books on top, then the published practices, with a + to add
/// one; "No practices yet" with "Add practice" when there are none, as the
/// Events tab does for events.
///
/// The practices feed has only published practices, so the drafts come
/// from the space's chant books in its editors' view.
class SpacePracticesAdminTab extends ConsumerWidget {
  const SpacePracticesAdminTab({
    super.key,
    required this.spaceId,
    required this.isDark,
    required this.pageStorageKey,
    required this.hasPractices,
    required this.practices,
    this.lineHeight,
    this.practicesFailed = false,
    this.onRetryPractices,
    this.header,
    this.onRequestMala,
  });

  final String spaceId;
  final bool isDark;
  final double? lineHeight;
  final String pageStorageKey;
  final bool hasPractices;

  /// The published practices' sliver.
  final Widget practices;

  /// The published practices could not be read. Not "no practices": the
  /// tab says so, with [onRetryPractices].
  final bool practicesFailed;
  final VoidCallback? onRetryPractices;

  /// A sliver drawn above the drafts and practices, such as the space's
  /// malas. With no practices it sits above "No practices yet".
  final Widget? header;

  /// Adds "Request a new mala" to the + sheet. Null for a Page.
  final VoidCallback? onRequestMala;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final books = ref.watch(spaceChantBooksForEditorsProvider(spaceId));
    final drafts =
        books.valueOrNull?.fold(
          (_) => const <MyRecitationCollectionModel>[],
          (books) => [
            for (final book in books)
              if (book.status == ChantBookStatus.draft) book,
          ],
        ) ??
        const <MyRecitationCollectionModel>[];
    // A failed read is not "no drafts": say so, with Retry.
    final draftsFailed =
        !books.isLoading &&
        (books.hasError || (books.valueOrNull?.isLeft() ?? false));
    void add() => showAddSpacePracticeSheet(
      context,
      ref,
      spaceId: spaceId,
      onRequestMala: onRequestMala,
    );
    void retry() => ref.invalidate(spaceChantBooksForEditorsProvider(spaceId));

    if (!hasPractices && drafts.isEmpty) {
      // Wait for the drafts before saying there are no practices.
      if (books.isLoading && !books.hasValue) {
        return GroupProfileNestedTabScrollView.centered(
          pageStorageKey: pageStorageKey,
          child: const Center(child: CircularProgressIndicator()),
        );
      }
      if (draftsFailed || practicesFailed) {
        return Stack(
          children: [
            GroupProfileNestedTabScrollView.centered(
              pageStorageKey: pageStorageKey,
              child: Center(
                child: _LoadError(
                  isDark: isDark,
                  message:
                      practicesFailed
                          ? l10n.group_event_practices_load_error
                          : l10n.space_practices_drafts_load_failed,
                  onRetry: () {
                    if (draftsFailed) retry();
                    if (practicesFailed) onRetryPractices?.call();
                  },
                ),
              ),
            ),
            Positioned(
              right: 16,
              bottom: 24,
              child: SpacePracticeAddFab(isDark: isDark, onTap: add),
            ),
          ],
        );
      }
      final empty = SpacePracticesEmpty(
        isDark: isDark,
        lineHeight: lineHeight,
        onAdd: add,
      );
      final header = this.header;
      if (header != null) {
        return GroupProfileNestedTabScrollView(
          pageStorageKey: pageStorageKey,
          slivers: [
            header,
            SliverFillRemaining(
              hasScrollBody: false,
              child: Center(child: empty),
            ),
          ],
        );
      }
      return GroupProfileNestedTabScrollView.centered(
        pageStorageKey: pageStorageKey,
        child: empty,
      );
    }

    final secondary =
        isDark ? AppColors.textTertiaryDark : AppColors.textSecondary;
    return Stack(
      children: [
        GroupProfileNestedTabScrollView(
          pageStorageKey: pageStorageKey,
          slivers: [
            if (header case final sliver?) sliver,
            if (draftsFailed)
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
                sliver: SliverToBoxAdapter(
                  child: _LoadError(
                    isDark: isDark,
                    message: l10n.space_practices_drafts_load_failed,
                    onRetry: retry,
                  ),
                ),
              )
            else if (drafts.isNotEmpty)
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
                sliver: SliverList.list(
                  children: [
                    Text(
                      l10n.space_practices_drafts.toUpperCase(),
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0.8,
                        color: secondary,
                      ),
                    ),
                    const SizedBox(height: 8),
                    for (final draft in drafts)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 10),
                        child: _DraftChantBookCard(
                          book: draft,
                          isDark: isDark,
                          onOpen:
                              () => openSpaceChantBookForEdit(
                                context,
                                ref,
                                spaceId: spaceId,
                                collectionId: draft.id,
                                name: draft.name,
                              ),
                          onDelete:
                              () => deleteSpaceChantBook(
                                context,
                                ref,
                                spaceId: spaceId,
                                collectionId: draft.id,
                                name: draft.name,
                              ),
                        ),
                      ),
                  ],
                ),
              ),
            if (practicesFailed)
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
                sliver: SliverToBoxAdapter(
                  child: _LoadError(
                    isDark: isDark,
                    message: l10n.group_event_practices_load_error,
                    onRetry: () => onRetryPractices?.call(),
                  ),
                ),
              ),
            practices,
            // Room for the + over the last card.
            const SliverToBoxAdapter(child: SizedBox(height: 72)),
          ],
        ),
        Positioned(
          right: 16,
          bottom: 24,
          child: SpacePracticeAddFab(isDark: isDark, onTap: add),
        ),
      ],
    );
  }
}

/// A list could not be read: a line saying so, and Retry.
class _LoadError extends StatelessWidget {
  const _LoadError({
    required this.isDark,
    required this.message,
    required this.onRetry,
  });

  final bool isDark;
  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final secondary =
        isDark ? AppColors.textTertiaryDark : AppColors.textSecondary;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            message,
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 14, color: secondary),
          ),
          TextButton(onPressed: onRetry, child: Text(l10n.retry)),
        ],
      ),
    );
  }
}

/// "No practices yet" with "Add practice".
class SpacePracticesEmpty extends StatelessWidget {
  const SpacePracticesEmpty({
    super.key,
    required this.isDark,
    required this.onAdd,
    this.lineHeight,
  });

  final bool isDark;
  final double? lineHeight;
  final VoidCallback onAdd;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final titleColor =
        isDark ? AppColors.textPrimaryDark : AppColors.textPrimary;
    final secondaryColor =
        isDark ? AppColors.textTertiaryDark : AppColors.textSecondary;
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              l10n.space_practices_empty_title,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w600,
                color: titleColor,
                height: lineHeight,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              l10n.space_practices_empty_message,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 14,
                color: secondaryColor,
                height: lineHeight,
              ),
            ),
            const SizedBox(height: 20),
            ElevatedButton(
              onPressed: onAdd,
              style: ElevatedButton.styleFrom(
                backgroundColor:
                    isDark ? AppColors.surfaceWhite : AppColors.textPrimary,
                foregroundColor:
                    isDark ? AppColors.textPrimary : AppColors.surfaceWhite,
                minimumSize: const Size(0, 44),
                padding: const EdgeInsets.symmetric(horizontal: 28),
                shape: const StadiumBorder(),
                elevation: 0,
              ),
              child: Text(
                l10n.space_practices_add,
                strutStyle: context.tibetanStrutStyle(15),
                style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// The black + at the bottom right.
class SpacePracticeAddFab extends StatelessWidget {
  const SpacePracticeAddFab({
    super.key,
    required this.isDark,
    required this.onTap,
  });

  final bool isDark;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: isDark ? AppColors.surfaceWhite : AppColors.textPrimary,
      shape: const CircleBorder(),
      elevation: 4,
      shadowColor: Colors.black.withValues(alpha: 0.3),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Tooltip(
          message: context.l10n.space_practices_add,
          child: SizedBox(
            width: 56,
            height: 56,
            child: Icon(
              AppAssets.plus,
              size: 26,
              color: isDark ? AppColors.textPrimary : AppColors.surfaceWhite,
            ),
          ),
        ),
      ),
    );
  }
}

enum _CardAction { edit, delete }

/// The ⋮ on a practice card: Edit, and Delete in red.
class SpacePracticeCardMenu extends StatelessWidget {
  const SpacePracticeCardMenu({
    super.key,
    required this.isDark,
    required this.onEdit,
    required this.onDelete,
  });

  final bool isDark;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final textColor =
        isDark ? AppColors.textPrimaryDark : AppColors.textPrimary;
    const deleteColor = AppColors.error;
    return PopupMenuButton<_CardAction>(
      tooltip: MaterialLocalizations.of(context).showMenuTooltip,
      icon: Icon(
        AppAssets.dotsThreeVertical,
        size: 20,
        color: isDark ? AppColors.textTertiaryDark : AppColors.textSecondary,
      ),
      padding: EdgeInsets.zero,
      constraints: const BoxConstraints(minWidth: 160),
      style: IconButton.styleFrom(
        visualDensity: VisualDensity.compact,
        minimumSize: const Size(36, 36),
      ),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      position: PopupMenuPosition.under,
      onSelected: (action) {
        switch (action) {
          case _CardAction.edit:
            onEdit();
          case _CardAction.delete:
            onDelete();
        }
      },
      itemBuilder:
          (_) => [
            PopupMenuItem(
              value: _CardAction.edit,
              child: _MenuRow(
                icon: AppAssets.pencilSimple,
                label: l10n.edit,
                color: textColor,
              ),
            ),
            PopupMenuItem(
              value: _CardAction.delete,
              child: _MenuRow(
                icon: AppAssets.trash,
                label: l10n.delete,
                color: deleteColor,
              ),
            ),
          ],
    );
  }
}

class _MenuRow extends StatelessWidget {
  const _MenuRow({
    required this.icon,
    required this.label,
    required this.color,
  });

  final IconData icon;
  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, size: 20, color: color),
        const SizedBox(width: 12),
        Text(
          label,
          style: TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w500,
            color: color,
          ),
        ),
      ],
    );
  }
}

/// A dashed card for a chant book not yet published, with its ⋮.
class _DraftChantBookCard extends StatelessWidget {
  const _DraftChantBookCard({
    required this.book,
    required this.isDark,
    required this.onOpen,
    required this.onDelete,
  });

  final MyRecitationCollectionModel book;
  final bool isDark;
  final VoidCallback onOpen;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final secondaryColor =
        isDark ? AppColors.textTertiaryDark : AppColors.textSecondary;
    final imageUrl = book.imgUrl;
    final count =
        book.itemCount > 0
            ? l10n.my_recitation_collection_chant_count(book.itemCount)
            : null;

    return CustomPaint(
      painter: DashedRoundedBorderPainter(
        color: isDark ? AppColors.cardBorderDark : AppColors.grey400,
        radius: 12,
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(12),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onOpen,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(12, 10, 4, 10),
            child: Row(
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: SizedBox(
                    width: 64,
                    height: 64,
                    child:
                        imageUrl == null || imageUrl.isEmpty
                            ? ColoredBox(
                              color:
                                  isDark
                                      ? AppColors.surfaceVariantDark
                                      : AppColors.grey100,
                              child: Icon(
                                AppAssets.image,
                                color:
                                    isDark
                                        ? AppColors.grey500
                                        : AppColors.grey600,
                              ),
                            )
                            : CachedNetworkImageWidget(
                              imageUrl: imageUrl,
                              width: 64,
                              height: 64,
                              fit: BoxFit.cover,
                            ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        book.name,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        [
                          l10n.chant_book_status_draft,
                          if (count != null) count,
                        ].join(' · '),
                        style: TextStyle(fontSize: 13, color: secondaryColor),
                      ),
                    ],
                  ),
                ),
                SpacePracticeCardMenu(
                  isDark: isDark,
                  onEdit: onOpen,
                  onDelete: onDelete,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
