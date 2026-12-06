import 'package:flutter/material.dart';
import 'package:flutter_pecha/core/extensions/context_ext.dart';
import 'package:flutter_pecha/features/connect/presentation/utils/connect_event_filter_utils.dart';
import 'package:flutter_pecha/features/group_profile/domain/entities/group_event.dart';
import 'package:flutter_pecha/features/group_profile/presentation/providers/group_profile_providers.dart';
import 'package:flutter_pecha/features/onboarding/presentation/providers/onboarding_live_events_provider.dart';
import 'package:flutter_pecha/features/onboarding/presentation/utils/onboarding_analytics.dart';
import 'package:flutter_pecha/features/onboarding/presentation/widgets/onboarding_choice_scaffold.dart';
import 'package:flutter_pecha/features/onboarding/presentation/widgets/onboarding_live_event_card.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';

/// Online and hybrid events are joined online, so picking one opens its
/// Practice online screen. An in-person-only event, or one whose format is
/// unknown (its detail failed to load), is joined without a format.
bool onboardingJoinsOnline(GroupEvent event) =>
    event.eventFormat != null &&
    (isGroupEventHybrid(event) || isGroupEventOnline(event));

/// Onboarding screen: the events live right now, shown before Tradition.
/// Tapping one joins it, which on the backend also joins the space that runs
/// it, then hands the event to [onEventJoined], which saves the space's
/// tradition, finishes onboarding and opens it. "Maybe later" goes on to
/// Tradition.
class OnboardingScreenLiveEvents extends ConsumerStatefulWidget {
  const OnboardingScreenLiveEvents({
    super.key,
    required this.onContinue,
    required this.onBack,
    required this.onEventJoined,
    this.now = DateTime.now,
  });

  final VoidCallback onContinue;
  final VoidCallback onBack;

  /// Completes onboarding and opens the event. False when onboarding could
  /// not be saved; the page then stays.
  final Future<bool> Function(GroupEvent event) onEventJoined;

  /// The clock events are checked against; tests pass a fixed one.
  final DateTime Function() now;

  @override
  ConsumerState<OnboardingScreenLiveEvents> createState() =>
      _OnboardingScreenLiveEventsState();
}

class _OnboardingScreenLiveEventsState
    extends ConsumerState<OnboardingScreenLiveEvents> {
  /// The event being joined; every row is disabled meanwhile.
  String? _joiningEventId;

  late final AppLifecycleListener _lifecycle;

  @override
  void initState() {
    super.initState();
    // The list was fetched when onboarding opened, which can be a while ago
    // (or the user came back here from Tradition): fetch it again now the
    // page is on screen, and whenever the app comes back to the foreground.
    WidgetsBinding.instance.addPostFrameCallback((_) => _refresh());
    _lifecycle = AppLifecycleListener(onResume: _refresh);
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    super.dispose();
  }

  void _refresh() {
    if (!mounted || _joiningEventId != null) return;
    ref.invalidate(onboardingLiveEventsProvider);
  }

  Future<void> _join(GroupEvent event, List<GroupEvent> events) async {
    if (_joiningEventId != null) return;
    // The row may have been drawn before the event's window closed.
    if (!event.isLiveAt(widget.now())) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(context.l10n.recitation_live_session_ended)),
      );
      setState(() {});
      _refresh();
      return;
    }
    setState(() => _joiningEventId = event.id);

    final joined = await ref
        .read(groupProfileRepositoryProvider)
        .joinGroupEvent(
          event.id,
          participationType:
              onboardingJoinsOnline(event)
                  ? GroupEventParticipationType.online
                  : null,
        );
    if (!mounted) return;

    final isJoined = joined.isRight();
    if (isJoined) {
      ref
          .read(onboardingAnalyticsProvider)
          .liveEventSelected(
            eventId: event.id,
            position: events.indexOf(event),
            count: events.length,
          );
    }
    final completed = isJoined && await widget.onEventJoined(event);
    if (!mounted) return;
    if (!completed) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            isJoined
                ? context.l10n.something_went_wrong
                : context.l10n.onboarding_live_events_join_failed,
          ),
        ),
      );
    }
    setState(() => _joiningEventId = null);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final events = ref.watch(onboardingLiveEventsProvider);

    return OnboardingChoiceScaffold(
      // An optional page outside the counted steps: no progress bar.
      stepIndex: 0,
      showProgress: false,
      continueLabel: l10n.onboarding_live_events_maybe_later,
      title: l10n.onboarding_live_events_title,
      subtitle: l10n.onboarding_live_events_subtitle,
      onBack: _joiningEventId == null ? widget.onBack : null,
      isSaving: _joiningEventId != null,
      onContinue: widget.onContinue,
      // A refresh keeps the list on screen; a new language shows the spinner.
      options: events.when(
        loading:
            () => const Padding(
              padding: EdgeInsets.only(top: 48),
              child: Center(child: CircularProgressIndicator(strokeWidth: 2)),
            ),
        // The provider turns failures into an empty list; kept for safety.
        error: (_, _) => _buildEmpty(context),
        data: (items) {
          // Checked again at each build: an event can end after the fetch.
          final now = widget.now();
          final live = items.where((event) => event.isLiveAt(now)).toList();
          return live.isEmpty ? _buildEmpty(context) : _buildList(live);
        },
      ),
    );
  }

  Widget _buildEmpty(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 32),
      child: Text(
        context.l10n.onboarding_live_events_empty,
        style: TextStyle(
          fontSize: 16,
          color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.6),
        ),
      ),
    );
  }

  Widget _buildList(List<GroupEvent> events) {
    final isJoining = _joiningEventId != null;
    // Figma: 16 above the first card, 16 between cards.
    return Padding(
      padding: const EdgeInsets.only(top: 16),
      child: Column(
        children: [
          for (final (index, event) in events.indexed) ...[
            if (index > 0) const SizedBox(height: 16),
            Opacity(
              opacity: isJoining && _joiningEventId != event.id ? 0.5 : 1,
              child: OnboardingLiveEventCard(
                key: ValueKey(event.id),
                event: event,
                onTap: isJoining ? null : () => _join(event, events),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
