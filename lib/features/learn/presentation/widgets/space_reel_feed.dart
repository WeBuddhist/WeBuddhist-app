import 'package:flutter/material.dart';
import 'package:flutter_pecha/core/constants/app_assets.dart';
import 'package:flutter_pecha/core/extensions/context_ext.dart';
import 'package:flutter_pecha/features/learn/presentation/providers/reel_events.dart';
import 'package:flutter_pecha/features/learn/presentation/providers/reels_providers.dart';
import 'package:flutter_pecha/features/learn/presentation/providers/space_reels_providers.dart';
import 'package:flutter_pecha/features/learn/presentation/widgets/learn_style.dart';
import 'package:flutter_pecha/features/learn/presentation/widgets/reel_carousel_page.dart';
import 'package:flutter_pecha/features/learn/presentation/widgets/reel_chrome.dart';
import 'package:flutter_pecha/features/learn/presentation/widgets/reel_video_page.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Which space's reels a [LearnScreen] shows instead of the Learn feeds, and
/// the one to open on (its index in the space's list).
class SpaceReelsArgs {
  const SpaceReelsArgs({required this.spaceId, this.initialIndex = 0});

  final String spaceId;
  final int initialIndex;
}

/// A space's reels as a vertical pager, opened from its profile's Learn
/// grid: the Learn feed's own pages, chrome and actions over the space's
/// list, which pages on as the viewer nears its end.
class SpaceReelFeed extends ConsumerStatefulWidget {
  const SpaceReelFeed({
    super.key,
    required this.args,
    required this.visible,
    required this.holdAdvance,
    this.lockPaging = false,
    required this.handlers,
    this.cleanView = false,
    this.onCleanViewChanged,
    this.onReelChanged,
  });

  final SpaceReelsArgs args;
  final bool visible;

  /// See the Learn feed's own: a sheet is open over the playing reel.
  final bool holdAdvance;

  /// A reel's description panel is open: swiping doesn't page.
  final bool lockPaging;
  final ReelHandlers handlers;

  /// Clean view (pinched in), held by the screen; see the Learn feed's own.
  final bool cleanView;
  final ValueChanged<bool>? onCleanViewChanged;

  /// Told when the pager moves between a reel and its "loading more" or
  /// Retry page (false there). Those pages have no way out of clean view, so
  /// the screen shows its chrome over them.
  final ValueChanged<bool>? onReelChanged;

  @override
  ConsumerState<SpaceReelFeed> createState() => _SpaceReelFeedState();
}

class _SpaceReelFeedState extends ConsumerState<SpaceReelFeed> {
  static const _prefetchRemaining = 3;

  late final PageController _pages;
  late int _current = widget.args.initialIndex;

  @override
  void initState() {
    super.initState();
    _pages = PageController(initialPage: widget.args.initialIndex);
    Future.microtask(() async {
      if (!mounted) return;
      final provider = spaceReelsProvider(widget.args.spaceId);
      await ref.read(provider.notifier).ensureLoaded();
      // Opened near the end of what the grid had: fetch on already.
      if (mounted) _prefetchNear(widget.args.initialIndex);
    });
  }

  @override
  void dispose() {
    _pages.dispose();
    super.dispose();
  }

  void _onPageChanged(int index) {
    setState(() => _current = index);
    _prefetchNear(index);
  }

  /// What [SpaceReelFeed.onReelChanged] was last told; a viewer opens on a
  /// reel.
  bool _reportedOnReel = true;

  void _reportOnReel(bool onReel) {
    if (onReel == _reportedOnReel) return;
    _reportedOnReel = onReel;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) widget.onReelChanged?.call(onReel);
    });
  }

  /// Loads the next page when [_prefetchRemaining] reels are left. Not
  /// after a failed page: its Retry asks again.
  void _prefetchNear(int index) {
    final provider = spaceReelsProvider(widget.args.spaceId);
    final state = ref.read(provider);
    if (!state.loadMoreFailed &&
        state.reels.length - index <= _prefetchRemaining) {
      ref.read(provider.notifier).loadMore();
    }
  }

  void _next() {
    if (!_pages.hasClients) return;
    _pages.nextPage(
      duration: LearnMotion.of(context)(const Duration(milliseconds: 350)),
      curve: LearnMotion.inOut,
    );
  }

  @override
  Widget build(BuildContext context) {
    final provider = spaceReelsProvider(widget.args.spaceId);
    final state = ref.watch(provider);
    final notifier = ref.read(provider.notifier);
    final events = ref.watch(reelEventsQueueProvider);
    final autoAdvance =
        ref.watch(reelAutoAdvanceProvider) && !widget.holdAdvance;

    if (state.reels.isEmpty) {
      if (!state.hasLoaded || state.isLoading) {
        return const Center(
          child: CircularProgressIndicator(color: Colors.white),
        );
      }
      return _Retry(onRetry: notifier.refresh);
    }

    final reels = state.reels;
    final pageCount = reels.length + (state.hasMore ? 1 : 0);
    final current = _current.clamp(0, pageCount - 1);
    _reportOnReel(current < reels.length);
    return PageView.builder(
      controller: _pages,
      scrollDirection: Axis.vertical,
      physics: widget.lockPaging ? const NeverScrollableScrollPhysics() : null,
      allowImplicitScrolling: true,
      itemCount: pageCount,
      onPageChanged: _onPageChanged,
      itemBuilder: (context, i) {
        if (i >= reels.length) {
          if (state.loadMoreFailed && !state.isLoadingMore) {
            return _Retry(onRetry: notifier.loadMore);
          }
          return const Center(
            child: CircularProgressIndicator(color: Colors.white),
          );
        }
        final reel = reels[i];
        final active = i == current;
        return reel.isVideo
            ? ReelVideoPage(
              key: ValueKey(reel.id),
              reel: reel,
              active: active,
              visible: widget.visible,
              autoAdvance: autoAdvance,
              handlers: widget.handlers,
              events: events,
              onFinished: _next,
              cleanView: widget.cleanView,
              onCleanViewChanged: widget.onCleanViewChanged,
            )
            : ReelCarouselPage(
              key: ValueKey(reel.id),
              reel: reel,
              active: active,
              visible: widget.visible,
              autoAdvance: autoAdvance,
              handlers: widget.handlers,
              events: events,
              onFinished: _next,
              cleanView: widget.cleanView,
              onCleanViewChanged: widget.onCleanViewChanged,
            );
      },
    );
  }
}

class _Retry extends StatelessWidget {
  const _Retry({required this.onRetry});

  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(AppAssets.monitorPlay, size: 56, color: Colors.white),
          const SizedBox(height: 12),
          Text(
            l10n.learn_feed_error,
            textAlign: TextAlign.center,
            style: LearnStyle.spaceName(context),
          ),
          const SizedBox(height: 12),
          FilledButton(
            onPressed: onRetry,
            style: FilledButton.styleFrom(
              backgroundColor: LearnStyle.primaryButton,
              foregroundColor: Colors.white,
              shape: const StadiumBorder(),
              minimumSize: const Size(0, 44),
            ),
            child: Text(l10n.learn_retry),
          ),
        ],
      ),
    );
  }
}

/// The viewer's top bar: back to the space's profile.
class SpaceReelsBackBar extends StatelessWidget {
  const SpaceReelsBackBar({super.key});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: ReelChrome.topBarHeight,
      child: Align(
        alignment: Alignment.centerLeft,
        child: IconButton(
          tooltip: MaterialLocalizations.of(context).backButtonTooltip,
          onPressed: () => Navigator.of(context).maybePop(),
          icon: const Icon(
            AppAssets.caretLeft2,
            color: Colors.white,
            shadows: LearnStyle.shadow,
          ),
        ),
      ),
    );
  }
}
