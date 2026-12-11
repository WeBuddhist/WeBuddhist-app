import 'package:flutter/material.dart';
import 'package:flutter_pecha/features/home/presentation/home_screen_constants.dart';
import 'package:flutter_pecha/features/home/presentation/providers/home_live_events_provider.dart';
import 'package:flutter_pecha/features/home/presentation/widgets/home_live_events_section.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// The top of Home, above the feed, in an order that follows
/// [homeLiveNowProvider]. With a session live, the live carousel leads and
/// the verse of the day sits below My practices:
///
/// Live Events → shortcuts → My practices → Verse of the day → Events
///
/// With none, the verse leads, as before live sessions came to Home:
///
/// Verse of the day → shortcuts → My practices → Events
///
/// The verse keeps its state (the page the user swiped to) when it moves.
class HomeLeadSections extends ConsumerStatefulWidget {
  const HomeLeadSections({
    super.key,
    required this.verseOfDay,
    required this.shortcuts,
    required this.myPractices,
    required this.myEvents,
  });

  final Widget verseOfDay;
  final Widget shortcuts;
  final Widget myPractices;
  final Widget myEvents;

  @override
  ConsumerState<HomeLeadSections> createState() => _HomeLeadSectionsState();
}

class _HomeLeadSectionsState extends ConsumerState<HomeLeadSections> {
  /// Moves the verse with its state, rather than building it afresh, when a
  /// session starts or ends.
  final _verseOfDayKey = GlobalKey();

  @override
  Widget build(BuildContext context) {
    final liveNow = ref.watch(
      homeLiveNowProvider.select((events) => events.isNotEmpty),
    );
    final verseOfDay = KeyedSubtree(
      key: _verseOfDayKey,
      child: widget.verseOfDay,
    );
    const gap = SizedBox(height: HomeScreenConstants.cardSpacing);
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (liveNow) ...[
          const SizedBox(height: 8),
          // With its own spacing below.
          const HomeLiveEventsSection(),
        ] else ...[
          verseOfDay,
          gap,
        ],
        widget.shortcuts,
        gap,
        widget.myPractices,
        gap,
        if (liveNow) ...[verseOfDay, gap],
        widget.myEvents,
      ],
    );
  }
}
