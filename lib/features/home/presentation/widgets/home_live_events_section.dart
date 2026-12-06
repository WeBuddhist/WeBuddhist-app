import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_pecha/core/constants/app_assets.dart';
import 'package:flutter_pecha/core/extensions/context_ext.dart';
import 'package:flutter_pecha/core/theme/app_colors.dart';
import 'package:flutter_pecha/core/widgets/cached_network_image_widget.dart';
import 'package:flutter_pecha/core/widgets/live_indicators.dart';
import 'package:flutter_pecha/core/widgets/responsive_cover_image.dart';
import 'package:flutter_pecha/features/group_profile/domain/entities/group_event.dart';
import 'package:flutter_pecha/features/group_profile/presentation/utils/group_event_live_utils.dart';
import 'package:flutter_pecha/features/home/presentation/home_screen_constants.dart';
import 'package:flutter_pecha/features/home/presentation/providers/home_live_events_provider.dart';
import 'package:flutter_pecha/features/home/presentation/utils/home_analytics.dart';
import 'package:flutter_pecha/features/home/presentation/utils/home_live_event_navigation.dart';
import 'package:flutter_pecha/features/home/presentation/widgets/verse_of_day_carousel.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// "LIVE Events" at the top of Home: the sessions live now in the spaces the
/// user is a member of, one card each. Nothing shows when none is live.
/// A card opens the event as the old today's-events pill did, straight into
/// the stream or the live text when the user attends it.
class HomeLiveEventsSection extends ConsumerStatefulWidget {
  const HomeLiveEventsSection({super.key});

  static const cardHeight = 220.0;

  @override
  ConsumerState<HomeLiveEventsSection> createState() =>
      _HomeLiveEventsSectionState();
}

class _HomeLiveEventsSectionState extends ConsumerState<HomeLiveEventsSection> {
  final _controller = PageController();
  Timer? _ticker;
  int _page = 0;

  @override
  void initState() {
    super.initState();
    // A session can end while Home stays open: its card goes at once.
    _ticker = Timer.periodic(
      const Duration(minutes: 1),
      (_) => setState(() {}),
    );
  }

  @override
  void dispose() {
    _ticker?.cancel();
    _controller.dispose();
    super.dispose();
  }

  void _open(GroupEvent event, int position) {
    ref
        .read(homeAnalyticsProvider)
        .cardTapped(
          section: HomeSection.liveEvents,
          targetId: event.id,
          position: position,
        );
    openHomeLiveEvent(context, event.id);
  }

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final events = [
      for (final event
          in ref.watch(homeLiveEventsProvider).valueOrNull ??
              const <GroupEvent>[])
        if (event.isLiveAt(now)) event,
    ];
    if (events.isEmpty) return const SizedBox.shrink();
    final page = _page.clamp(0, events.length - 1);

    return Padding(
      padding: const EdgeInsets.only(bottom: HomeScreenConstants.cardSpacing),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
            child: Row(
              children: [
                const LiveBadge(),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    context.l10n.connect_tab_events,
                    strutStyle: context.tibetanStrutStyle(18, compact: true),
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontSize: 18,
                      fontWeight: FontWeight.w600,
                      height: 22 / 18,
                    ),
                  ),
                ),
              ],
            ),
          ),
          SizedBox(
            height: HomeLiveEventsSection.cardHeight,
            child: PageView.builder(
              controller: _controller,
              itemCount: events.length,
              onPageChanged: (page) => setState(() => _page = page),
              itemBuilder:
                  (context, index) => Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: HomeLiveEventCard(
                      event: events[index],
                      onTap: () => _open(events[index], index),
                    ),
                  ),
            ),
          ),
          if (events.length > 1) ...[
            const SizedBox(height: 10),
            VerseOfDayPageDots(count: events.length, current: page),
          ],
        ],
      ),
    );
  }
}

/// One live session: the event's picture (or its stream's), dimmed, with a
/// play button and the LIVE tag.
class HomeLiveEventCard extends StatelessWidget {
  const HomeLiveEventCard({super.key, required this.event, this.onTap});

  final GroupEvent event;
  final VoidCallback? onTap;

  static const _radius = 12.0;
  static const _playSize = 52.0;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Semantics(
      button: true,
      label: '${context.l10n.event_live_badge}, ${event.title}',
      excludeSemantics: true,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(_radius),
        child: Material(
          color: isDark ? AppColors.surfaceVariantDark : AppColors.grey100,
          child: InkWell(
            onTap: onTap,
            child: Stack(
              fit: StackFit.expand,
              children: [
                _picture(isDark),
                const ColoredBox(color: Color(0x33000000)),
                Center(
                  child: Container(
                    width: _playSize,
                    height: _playSize,
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.92),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.play_arrow_rounded,
                      color: Color(0xFF1C1C1C),
                      size: 28,
                    ),
                  ),
                ),
                const Positioned(left: 8, top: 8, child: LiveBadge()),
              ],
            ),
          ),
        ),
      ),
    );
  }

  /// The event's cover; the stream's YouTube thumbnail when it has none.
  Widget _picture(bool isDark) {
    final image = event.image;
    if (image != null && !image.isEmpty) {
      return ResponsiveCoverImage(image: image, fit: BoxFit.cover);
    }
    final videoId = GroupEventLiveUtils.videoIdOf(event);
    if (videoId != null) {
      return CachedNetworkImageWidget(
        imageUrl: 'https://img.youtube.com/vi/$videoId/hqdefault.jpg',
        fit: BoxFit.cover,
      );
    }
    return Icon(
      AppAssets.calendarDots,
      size: 40,
      color: isDark ? AppColors.grey500 : AppColors.grey600,
    );
  }
}
