import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_pecha/core/config/router/app_routes.dart';
import 'package:flutter_pecha/features/group_profile/domain/entities/group_event.dart';
import 'package:flutter_pecha/features/home/presentation/screens/main_navigation_screen.dart';
import 'package:flutter_pecha/features/onboarding/application/onboarding_provider.dart';
import 'package:flutter_pecha/features/onboarding/presentation/providers/onboarding_live_events_provider.dart';
import 'package:flutter_pecha/features/onboarding/presentation/providers/onboarding_steps_provider.dart';
import 'package:flutter_pecha/features/onboarding/presentation/screens/onboarding_screen_1.dart';
import 'package:flutter_pecha/features/onboarding/presentation/screens/onboarding_screen_profile.dart';
import 'package:flutter_pecha/features/onboarding/presentation/screens/onboarding_screen_tradition.dart';
import 'package:flutter_pecha/features/onboarding/presentation/screens/onboarding_screen_5.dart';
import 'package:flutter_pecha/features/onboarding/presentation/screens/onboarding_screen_language.dart';
import 'package:flutter_pecha/features/onboarding/presentation/screens/onboarding_screen_live_events.dart';
import 'package:flutter_pecha/features/onboarding/presentation/utils/onboarding_analytics.dart';
import 'package:go_router/go_router.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';

/// Wrapper for onboarding screens with Riverpod state management.
/// Page order comes from [onboardingStepsProvider]:
///   Welcome → (Profile, phone accounts only) → Language → Tradition →
///   (Live events, while any are live) → Finish / "You're all set"
class OnboardingWrapper extends ConsumerStatefulWidget {
  const OnboardingWrapper({super.key});

  @override
  ConsumerState<OnboardingWrapper> createState() => _OnboardingWrapperState();
}

class _OnboardingWrapperState extends ConsumerState<OnboardingWrapper> {
  final PageController _pageController = PageController();

  /// Pages never shift under the user: the only change is the live events
  /// page, set right after Tradition (see [_continueFromTradition]).
  late List<OnboardingStep> _steps;

  /// The steps with a progress bar: all but Welcome, Finish and the optional
  /// live events page, which the design leaves out of the count.
  late List<OnboardingStep> _progressSteps;

  /// Keeps the live events list loaded from Tradition to the end of the flow.
  ProviderSubscription<AsyncValue<List<GroupEvent>>>? _liveEventsSubscription;

  /// How long Tradition's Continue waits for the live events before moving
  /// on without them.
  static const _liveEventsTimeout = Duration(seconds: 10);

  @override
  void initState() {
    super.initState();
    _setSteps(ref.read(onboardingStepsProvider(false)));
    final analytics = ref.read(onboardingAnalyticsProvider);
    analytics.onboardingStarted();
    _trackStepViewed(ref.read(onboardingProvider).currentPage);
  }

  @override
  void dispose() {
    _liveEventsSubscription?.close();
    _pageController.dispose();
    super.dispose();
  }

  void _setSteps(List<OnboardingStep> steps) {
    _steps = steps;
    _progressSteps =
        steps
            .where(
              (s) =>
                  s != OnboardingStep.welcome &&
                  s != OnboardingStep.finish &&
                  s != OnboardingStep.liveEvents,
            )
            .toList();
  }

  /// Tradition's Continue, once the traditions are saved. For a signed-in
  /// user the backend narrows `GET /events` to their saved traditions, so the
  /// live events are loaded only now. The live events page comes next when
  /// any are live; otherwise it is left out (or taken out, if an earlier
  /// pass through Tradition added it) and Finish comes next. Either way only
  /// pages after the current one change.
  Future<void> _continueFromTradition(int page) async {
    if (ref.read(onboardingProvider).currentPage != page) return;
    final events = await _loadLiveEvents();
    if (!mounted || ref.read(onboardingProvider).currentPage != page) return;
    final steps = ref.read(onboardingStepsProvider(events.isNotEmpty));
    if (!listEquals(steps, _steps)) setState(() => _setSteps(steps));
    ref.read(onboardingProvider.notifier).goToNextPage();
  }

  /// The live events for the traditions just saved. A failure or a slow
  /// response reads as none, so the user is never stuck on Tradition.
  Future<List<GroupEvent>> _loadLiveEvents() async {
    try {
      final Future<List<GroupEvent>> events;
      if (_liveEventsSubscription == null) {
        // The first load: subscribing starts it, and keeps the list alive
        // for the live events page.
        _liveEventsSubscription = ref.listenManual(
          onboardingLiveEventsProvider,
          (_, _) {},
        );
        events = ref.read(onboardingLiveEventsProvider.future);
      } else {
        // Back on Tradition: the traditions may have changed.
        events = ref.refresh(onboardingLiveEventsProvider.future);
      }
      return await events.timeout(_liveEventsTimeout);
    } catch (_) {
      return const [];
    }
  }

  void _trackStepViewed(int page) {
    if (page < 0 || page >= _steps.length) return;
    ref
        .read(onboardingAnalyticsProvider)
        .stepViewed(step: _steps[page], stepIndex: page);
  }

  /// Advances only while [page] is still the current page, so a double tap
  /// (or a callback that lands mid-animation) cannot skip the next step.
  VoidCallback _nextFrom(int page) => () {
    if (ref.read(onboardingProvider).currentPage != page) return;
    ref.read(onboardingProvider.notifier).goToNextPage();
  };

  VoidCallback _previousFrom(int page) => () {
    if (ref.read(onboardingProvider).currentPage != page) return;
    ref.read(onboardingProvider.notifier).goToPreviousPage();
  };

  Future<void> _completeOnboarding() async {
    final completed =
        await ref.read(onboardingProvider.notifier).submitPreferences();
    if (!mounted || !completed) return;

    if (mounted) context.go(AppRoutes.home);
  }

  /// The user joined [eventId] on the live events page: finish onboarding
  /// and let Home open the event once its own first-launch prompts are done.
  Future<bool> _completeWithEvent(String eventId) async {
    // Set first: completing flips auth state, and the router can move to
    // Home before submitPreferences returns.
    final pending = ref.read(pendingOnboardingEventProvider.notifier);
    pending.state = eventId;
    final completed =
        await ref.read(onboardingProvider.notifier).submitPreferences();
    if (!completed) {
      pending.state = null;
      return false;
    }
    if (mounted) context.go(AppRoutes.home);
    return true;
  }

  Widget _buildPage(int page) {
    final step = _steps[page];
    final progressIndex = _progressSteps.indexOf(step);
    final progressCount = _progressSteps.length;
    return switch (step) {
      OnboardingStep.welcome => OnboardingScreen1(onNext: _nextFrom(page)),
      OnboardingStep.profile => OnboardingScreenProfile(
        onNext: _nextFrom(page),
        stepIndex: progressIndex,
        stepCount: progressCount,
      ),
      OnboardingStep.language => OnboardingScreenLanguage(
        onNext: _nextFrom(page),
        stepIndex: progressIndex,
        stepCount: progressCount,
      ),
      OnboardingStep.tradition => OnboardingScreenTradition(
        onNext: () => _continueFromTradition(page),
        onBack: _previousFrom(page),
        stepIndex: progressIndex,
        stepCount: progressCount,
      ),
      OnboardingStep.liveEvents => OnboardingScreenLiveEvents(
        onContinue: _nextFrom(page),
        onBack: _previousFrom(page),
        onEventJoined: _completeWithEvent,
      ),
      OnboardingStep.finish => OnboardingScreen5(
        onComplete: _completeOnboarding,
      ),
    };
  }

  @override
  Widget build(BuildContext context) {
    final currentPage = ref.watch(
      onboardingProvider.select((state) => state.currentPage),
    );

    ref.listen<int>(onboardingProvider.select((state) => state.currentPage), (
      previous,
      next,
    ) {
      if (previous != next) _trackStepViewed(next);
      if (_pageController.hasClients && previous != next) {
        _pageController.animateToPage(
          next,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeInOut,
        );
      }
    });

    return Scaffold(
      body: Stack(
        children: [
          PageView(
            controller: _pageController,
            physics: const NeverScrollableScrollPhysics(),
            onPageChanged: (int page) {
              if (page != currentPage) {
                if (page > currentPage) {
                  ref.read(onboardingProvider.notifier).goToNextPage();
                } else {
                  ref.read(onboardingProvider.notifier).goToPreviousPage();
                }
              }
            },
            children: [
              for (var page = 0; page < _steps.length; page++) _buildPage(page),
            ],
          ),
        ],
      ),
    );
  }
}
