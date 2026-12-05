import 'package:flutter/material.dart';
import 'package:flutter_pecha/core/extensions/context_ext.dart';
import 'package:flutter_pecha/features/group_profile/domain/entities/group_event.dart';
import 'package:flutter_pecha/features/group_profile/presentation/providers/group_profile_providers.dart';
import 'package:flutter_pecha/features/group_profile/presentation/widgets/group_event_list_tile.dart';
import 'package:flutter_pecha/features/onboarding/presentation/providers/onboarding_live_events_provider.dart';
import 'package:flutter_pecha/features/onboarding/presentation/utils/onboarding_analytics.dart';
import 'package:flutter_pecha/features/onboarding/presentation/widgets/onboarding_choice_scaffold.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';

/// Onboarding screen: the events live right now. Tapping one joins it, which
/// on the backend also joins the space that runs it, then hands the event to
/// [onEventJoined] to finish onboarding and open it. Continue skips.
class OnboardingScreenLiveEvents extends ConsumerStatefulWidget {
  const OnboardingScreenLiveEvents({
    super.key,
    required this.onContinue,
    required this.onBack,
    required this.onEventJoined,
    this.stepIndex = 0,
    this.stepCount = 1,
  });

  final VoidCallback onContinue;
  final VoidCallback onBack;

  /// Completes onboarding and opens the event. False when onboarding could
  /// not be saved; the page then stays.
  final Future<bool> Function(String eventId) onEventJoined;

  /// Position in the progress bar; see [OnboardingChoiceScaffold.stepCount].
  final int stepIndex;
  final int stepCount;

  @override
  ConsumerState<OnboardingScreenLiveEvents> createState() =>
      _OnboardingScreenLiveEventsState();
}

class _OnboardingScreenLiveEventsState
    extends ConsumerState<OnboardingScreenLiveEvents> {
  /// The event being joined; every row is disabled meanwhile.
  String? _joiningEventId;

  Future<void> _join(GroupEvent event, List<GroupEvent> events) async {
    if (_joiningEventId != null) return;
    setState(() => _joiningEventId = event.id);

    // No participation type: an online-only or in-person-only event gets
    // its one format from the backend, and a hybrid one lets the event page
    // ask how the user attends.
    final joined = await ref
        .read(groupProfileRepositoryProvider)
        .joinGroupEvent(event.id);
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
    final completed = isJoined && await widget.onEventJoined(event.id);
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
      stepIndex: widget.stepIndex,
      stepCount: widget.stepCount,
      title: l10n.onboarding_live_events_title,
      subtitle: l10n.onboarding_live_events_subtitle,
      onBack: _joiningEventId == null ? widget.onBack : null,
      isSaving: _joiningEventId != null,
      onContinue: widget.onContinue,
      options: events.when(
        skipLoadingOnRefresh: false,
        loading:
            () => const Padding(
              padding: EdgeInsets.only(top: 48),
              child: Center(child: CircularProgressIndicator(strokeWidth: 2)),
            ),
        // The provider turns failures into an empty list; kept for safety.
        error: (_, _) => _buildEmpty(context),
        data:
            (items) => items.isEmpty ? _buildEmpty(context) : _buildList(items),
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
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final isJoining = _joiningEventId != null;
    return Column(
      children: [
        for (final event in events)
          Opacity(
            opacity: isJoining && _joiningEventId != event.id ? 0.5 : 1,
            child: GroupEventListTile(
              key: ValueKey(event.id),
              event: event,
              showGroup: true,
              isDark: isDark,
              showLiveBadge: true,
              showParticipantCount: true,
              onTap: isJoining ? null : () => _join(event, events),
            ),
          ),
      ],
    );
  }
}
