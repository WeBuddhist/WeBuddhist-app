import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_pecha/core/constants/app_assets.dart';
import 'package:flutter_pecha/core/extensions/context_ext.dart';
import 'package:flutter_pecha/core/theme/app_colors.dart';
import 'package:flutter_pecha/core/widgets/cached_network_image_widget.dart';
import 'package:flutter_pecha/core/widgets/error_state_widget.dart';
import 'package:flutter_pecha/features/group_profile/presentation/widgets/group_profile_nested_tab_scroll_view.dart';
import 'package:flutter_pecha/features/group_profile/presentation/widgets/group_profile_tab_skeleton.dart';
import 'package:flutter_pecha/features/learn/domain/entities/reel.dart';
import 'package:flutter_pecha/features/learn/presentation/providers/space_reels_providers.dart';
import 'package:flutter_pecha/features/learn/presentation/widgets/learn_style.dart';
import 'package:flutter_pecha/features/learn/presentation/widgets/reel_rail.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// A space's reels as a grid, like a profile's Reels tab on Instagram:
/// three 9:16 tiles a row, newest first, paged as it scrolls. A tap opens
/// the space's reels full screen from that one.
class GroupProfileLearnTab extends ConsumerStatefulWidget {
  const GroupProfileLearnTab({
    super.key,
    required this.spaceId,
    required this.isDark,
    required this.pageStorageKey,
    required this.onOpenReel,
    this.justWatchedReelId,
    this.claimReveal,
    this.lineHeight,
  });

  final String spaceId;
  final bool isDark;
  final double? lineHeight;
  final String pageStorageKey;

  /// The reel the viewer came from in the Learn feed: marked "Just watched"
  /// wherever it shows.
  final String? justWatchedReelId;

  /// Asked once when the tab first builds: true lets it bring
  /// [justWatchedReelId] on screen, loading up to [maxRevealPages] more
  /// pages to find it. The profile answers true only the first time per
  /// page open, so switching tabs and back never jumps again. Asking
  /// (rather than reading a flag) doesn't wait on the profile rebuilding.
  final bool Function()? claimReveal;

  static const maxRevealPages = 3;

  /// Opens the viewer at that index of the space's reels.
  final ValueChanged<int> onOpenReel;

  @override
  ConsumerState<GroupProfileLearnTab> createState() =>
      _GroupProfileLearnTabState();
}

class _GroupProfileLearnTabState extends ConsumerState<GroupProfileLearnTab> {
  bool _revealStarted = false;

  /// The member scrolled the grid; a reveal still finding its reel stops.
  bool _userScrolled = false;

  /// A sliver at the top of the grid, always built, to reach its scroll.
  final _topKey = GlobalKey();
  final _justWatchedKey = GlobalKey();

  @override
  void initState() {
    super.initState();
    Future.microtask(() {
      if (mounted) {
        ref.read(spaceReelsProvider(widget.spaceId).notifier).ensureLoaded();
      }
    });
  }

  void _maybeStartReveal() {
    final reelId = widget.justWatchedReelId;
    if (_revealStarted || reelId == null) return;
    _revealStarted = true;
    if (widget.claimReveal?.call() != true) return;
    WidgetsBinding.instance.addPostFrameCallback((_) => _reveal(reelId));
  }

  /// Finds the reel, paging a little if it is not loaded yet, then brings
  /// it on screen. Gives up quietly: when the member scrolls meanwhile, the
  /// reel is not within [GroupProfileLearnTab.maxRevealPages] more pages, or
  /// a page fails.
  Future<void> _reveal(String reelId) async {
    final provider = spaceReelsProvider(widget.spaceId);
    var pages = 0;
    // Bounded: each pass loads a page, or waits out one already loading.
    for (var pass = 0; pass < 50 && mounted && !_userScrolled; pass++) {
      final state = ref.read(provider);
      final index = state.reels.indexWhere((r) => r.id == reelId);
      if (index >= 0) {
        await WidgetsBinding.instance.endOfFrame;
        await _scrollIntoView(index);
        return;
      }
      if (state.isLoadingMore) {
        await Future<void>.delayed(const Duration(milliseconds: 50));
        continue;
      }
      if (!state.hasMore ||
          state.loadMoreFailed ||
          pages >= GroupProfileLearnTab.maxRevealPages) {
        return;
      }
      pages++;
      await ref.read(provider.notifier).loadMore();
    }
  }

  /// Scrolls so the tile at [index] is on screen, unless it already is.
  /// "On screen" is the part of the tab the member sees: below the pinned
  /// tabs and above the page's bottom, with the profile header pushing it
  /// down while it is open. Scrolling the tab's list collapses the header
  /// first (that's how [NestedScrollView] hands out a drag), so after a
  /// jump the tab, less the pinned tabs, is in view. The first jump is
  /// worked out from the grid's shape; the grid may not have laid out a
  /// page that just arrived, so the tile's real place is checked after each
  /// frame and corrected, a few times at most.
  Future<void> _scrollIntoView(int index) async {
    for (var attempt = 0; attempt < 3; attempt++) {
      if (!mounted || _userScrolled) return;
      final anchor = _topKey.currentContext;
      if (anchor == null || !anchor.mounted) return;
      final inner = Scrollable.maybeOf(anchor);
      final position = inner?.position;
      final viewport = inner?.context.findRenderObject();
      if (position == null ||
          !position.hasContentDimensions ||
          viewport is! RenderBox ||
          !viewport.hasSize) {
        return;
      }
      final pinned =
          NestedScrollView.sliverOverlapAbsorberHandleFor(
            anchor,
          ).layoutExtent ??
          0;
      final viewportTop = viewport.localToGlobal(Offset.zero).dy;
      var visibleBottom = viewportTop + viewport.size.height;
      final page = Scrollable.maybeOf(inner!.context, axis: Axis.vertical);
      final pageBox = page?.context.findRenderObject();
      if (pageBox is RenderBox && pageBox.hasSize) {
        final pageBottom =
            pageBox.localToGlobal(Offset.zero).dy + pageBox.size.height;
        visibleBottom = math.min(visibleBottom, pageBottom);
      }
      final visibleTop = viewportTop + pinned;

      final tile = _justWatchedKey.currentContext?.findRenderObject();
      final double target;
      if (tile is RenderBox && tile.attached && tile.hasSize) {
        final top = tile.localToGlobal(Offset.zero).dy;
        final bottom = top + tile.size.height;
        if (top >= visibleTop && bottom <= visibleBottom) return;
        if (attempt == 0) {
          target = _estimate(index, viewport.size, pinned);
        } else {
          // The header is collapsed by now: screen and list move together.
          final middle = (visibleTop + visibleBottom) / 2;
          target = position.pixels + (top + bottom) / 2 - middle;
        }
      } else {
        target = _estimate(index, viewport.size, pinned);
      }
      position.jumpTo(
        target.clamp(position.minScrollExtent, position.maxScrollExtent),
      );
      await WidgetsBinding.instance.endOfFrame;
    }
  }

  /// The list offset that centres the row of tile [index] below the pinned
  /// tabs (the grid starts under them, after the overlap injector).
  double _estimate(int index, Size viewport, double pinned) {
    final grid = GroupProfileTabSkeleton.gridDelegate;
    final columns = grid.crossAxisCount;
    final tileWidth =
        (viewport.width - grid.crossAxisSpacing * (columns - 1)) / columns;
    final tileHeight = tileWidth / grid.childAspectRatio;
    final rowTop = (index ~/ columns) * (tileHeight + grid.mainAxisSpacing);
    final shown = viewport.height - pinned;
    return rowTop - (shown - tileHeight) / 2;
  }

  @override
  Widget build(BuildContext context) {
    final provider = spaceReelsProvider(widget.spaceId);
    final state = ref.watch(provider);
    final notifier = ref.read(provider.notifier);

    if (state.reels.isEmpty) {
      if (!state.hasLoaded || state.isLoading) {
        return GroupProfileTabSkeleton(
          pageStorageKey: widget.pageStorageKey,
          variant: GroupProfileTabSkeletonVariant.grid,
          itemCount: 3,
        );
      }
      final error = state.error;
      if (error != null) {
        return GroupProfileNestedTabScrollView.centered(
          pageStorageKey: widget.pageStorageKey,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
            child: ErrorStateWidget(
              error: error,
              customMessage: context.l10n.group_learn_load_error,
              onRetry: notifier.refresh,
            ),
          ),
        );
      }
      return GroupProfileNestedTabScrollView.centered(
        pageStorageKey: widget.pageStorageKey,
        child: _EmptyLearn(
          isDark: widget.isDark,
          lineHeight: widget.lineHeight,
        ),
      );
    }

    final reels = state.reels;
    final justWatched = widget.justWatchedReelId;
    _maybeStartReveal();
    final footer = state.isLoadingMore || state.loadMoreFailed;

    return NotificationListener<ScrollNotification>(
      onNotification: (notification) {
        if (notification is UserScrollNotification) _userScrolled = true;
        // After a failed page only the Retry button asks again; scrolling
        // would repeat the request with every frame.
        if (!ref.read(provider).loadMoreFailed &&
            notification.metrics.pixels >=
                notification.metrics.maxScrollExtent - 400) {
          notifier.loadMore();
        }
        return false;
      },
      child: GroupProfileNestedTabScrollView(
        pageStorageKey: widget.pageStorageKey,
        slivers: [
          SliverToBoxAdapter(child: SizedBox(key: _topKey)),
          SliverGrid.builder(
            gridDelegate: GroupProfileTabSkeleton.gridDelegate,
            itemCount: reels.length,
            itemBuilder: (context, index) {
              final reel = reels[index];
              final isJustWatched = reel.id == justWatched;
              return ReelGridTile(
                key: isJustWatched ? _justWatchedKey : ValueKey(reel.id),
                reel: reel,
                justWatched: isJustWatched,
                onTap: () => widget.onOpenReel(index),
              );
            },
          ),
          if (footer)
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 16),
                child: Center(
                  child:
                      state.isLoadingMore
                          ? const CircularProgressIndicator()
                          : TextButton(
                            onPressed: notifier.loadMore,
                            child: Text(context.l10n.learn_retry),
                          ),
                ),
              ),
            ),
          const SliverToBoxAdapter(child: SizedBox(height: 32)),
        ],
      ),
    );
  }
}

/// One tile: the video's cover or the carousel's first image, a stack icon
/// on carousels, the view count when the server sends it, and "Just
/// watched" over the reel the viewer came from.
class ReelGridTile extends StatelessWidget {
  const ReelGridTile({
    super.key,
    required this.reel,
    required this.onTap,
    this.justWatched = false,
  });

  final Reel reel;
  final VoidCallback onTap;
  final bool justWatched;

  String? get _imageUrl {
    if (reel.isVideo) return reel.video?.coverUrl;
    final first = reel.images.isEmpty ? null : reel.images.first;
    return first == null ? null : (first.thumbnailUrl ?? first.url);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final views = reel.counts.views;
    final caption = reel.caption.trim();
    final viewsText = views == null ? null : reelCount(context, views);
    final label = [
      caption.isEmpty ? l10n.group_learn_reel : caption,
      if (viewsText != null) l10n.group_learn_views(viewsText),
      if (justWatched) l10n.learn_just_watched,
    ].join(', ');

    return Semantics(
      button: true,
      label: label,
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Stack(
          fit: StackFit.expand,
          children: [
            const ColoredBox(color: LearnStyle.background),
            if (_imageUrl case final url?)
              CachedNetworkImageWidget(imageUrl: url, fit: BoxFit.cover)
            else
              // A video still processing its cover: say it's a video.
              const Center(
                key: Key('reel_grid_tile_placeholder'),
                child: Icon(
                  AppAssets.monitorPlay,
                  size: 28,
                  color: LearnStyle.bodyDim,
                ),
              ),
            if (justWatched)
              const DecoratedBox(
                decoration: BoxDecoration(color: LearnStyle.scrim),
              ),
            if (!reel.isVideo)
              const Positioned(
                top: 6,
                right: 6,
                child: Icon(
                  AppAssets.copy,
                  key: Key('reel_grid_tile_stack'),
                  size: 18,
                  color: Colors.white,
                  shadows: LearnStyle.shadow,
                ),
              ),
            if (viewsText != null)
              Positioned(
                left: 6,
                bottom: 6,
                child: Row(
                  key: const Key('reel_grid_tile_views'),
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      AppAssets.play,
                      size: 14,
                      color: Colors.white,
                      shadows: LearnStyle.shadow,
                    ),
                    const SizedBox(width: 3),
                    Text(
                      viewsText,
                      style: LearnStyle.railLabel(
                        context,
                      ).copyWith(fontSize: 13, fontWeight: FontWeight.w600),
                    ),
                  ],
                ),
              ),
            if (justWatched)
              Center(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 6),
                  child: Text(
                    l10n.learn_just_watched,
                    textAlign: TextAlign.center,
                    style: LearnStyle.railLabel(
                      context,
                    ).copyWith(fontSize: 14, fontWeight: FontWeight.w600),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _EmptyLearn extends StatelessWidget {
  const _EmptyLearn({required this.isDark, required this.lineHeight});

  final bool isDark;
  final double? lineHeight;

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
              l10n.group_learn_empty_title,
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
              l10n.group_learn_empty_message,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 14,
                color: secondaryColor,
                height: lineHeight,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
