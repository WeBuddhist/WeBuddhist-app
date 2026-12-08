import 'package:flutter/material.dart';
import 'package:flutter_pecha/core/extensions/context_ext.dart';
import 'package:flutter_pecha/features/auth/presentation/providers/state_providers.dart';
import 'package:flutter_pecha/features/connect/presentation/providers/connect_events_providers.dart';
import 'package:flutter_pecha/features/connect/presentation/utils/connect_event_filter_utils.dart';
import 'package:flutter_pecha/features/connect/presentation/widgets/connect_event_card.dart';
import 'package:flutter_pecha/features/home/presentation/home_screen_constants.dart';
import 'package:flutter_pecha/features/home/presentation/utils/home_analytics.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

/// "Events" on Home: the first few events of the spaces the user follows,
/// and "See all" into the full list. Only with a session; nothing shows
/// while it loads, when it fails or when there are none.
class HomeMyEventsSection extends ConsumerStatefulWidget {
  const HomeMyEventsSection({super.key});

  /// How many events Home lists before "See all".
  static const shownCount = 3;

  @override
  ConsumerState<HomeMyEventsSection> createState() =>
      _HomeMyEventsSectionState();
}

class _HomeMyEventsSectionState extends ConsumerState<HomeMyEventsSection> {
  static const _filter = ConnectEventFormatFilter.all;

  void _seeAll() {
    ref
        .read(homeAnalyticsProvider)
        .cardTapped(section: HomeSection.groupEvents, targetId: 'see_all');
    context.pushNamed('home-group-events');
  }

  @override
  Widget build(BuildContext context) {
    if (!ref.watch(authProvider.select((auth) => auth.hasSession))) {
      return const SizedBox.shrink();
    }
    final provider = myConnectEventsProvider(_filter);
    final events =
        ref
            .watch(provider)
            .events
            .take(HomeMyEventsSection.shownCount)
            .toList();
    // The list is made again when the content language or the session
    // changes, and a new one only reads what was saved: each asks for its
    // events once. Watched itself, as a new one can start in the same state
    // as the old. Asking again is free.
    ref.watch(provider.notifier);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      ref.read(provider.notifier).ensureLoaded();
    });
    if (events.isEmpty) return const SizedBox.shrink();

    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        16,
        0,
        16,
        HomeScreenConstants.cardSpacing,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  context.l10n.connect_tab_events,
                  strutStyle: context.tibetanStrutStyle(20, compact: true),
                  style: theme.textTheme.titleLarge?.copyWith(
                    fontSize: 20,
                    fontWeight: FontWeight.w600,
                    height: 1.2,
                  ),
                ),
              ),
              TextButton(
                onPressed: _seeAll,
                style: TextButton.styleFrom(
                  foregroundColor: theme.colorScheme.onSurface,
                  visualDensity: VisualDensity.compact,
                ),
                child: Text(
                  context.l10n.see_all,
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          for (final (index, event) in events.indexed) ...[
            if (index > 0) const SizedBox(height: 8),
            ConnectEventCard(
              event: event,
              source: 'home_events',
              onOpened:
                  () => ref
                      .read(homeAnalyticsProvider)
                      .cardTapped(
                        section: HomeSection.groupEvents,
                        targetId: event.id,
                        position: index,
                      ),
            ),
          ],
        ],
      ),
    );
  }
}
