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
  /// page, added once after the current page (see [_addLiveEventsStepIfDue]).
  late List<OnboardingStep> _steps;

  /// The steps with a progress bar: all but Welcome, Finish and the optional
  /// live events page, which the design leaves out of the count.
  late List<OnboardingStep> _progressSteps;

  /// Keeps the live events list loading, and loaded, for the whole flow.
  ProviderSubscription<AsyncValue<List<GroupEvent>>>? _liveEventsSubscription;

  @override
  void initState() {
    super.initState();
    _setSteps(ref.read(onboardingStepsProvider(false)));
    _liveEventsSubscription = ref.listenManual(
      onboardingLiveEventsProvider,
      (_, next) => _addLiveEventsStepIfDue(next),
      fireImmediately: true,
    );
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

  /// Adds the live events page once events have loaded, but only while the
  /// user has not passed Tradition: the page goes after it, so the current
  /// page keeps its index. It stays for the rest of the flow, even if the
  /// list later empties; the page then says nothing is live.
  void _addLiveEventsStepIfDue(AsyncValue<List<GroupEvent>> value) {
    if (_steps.contains(OnboardingStep.liveEvents)) return;
    final events = value.valueOrNull;
    if (events == null || events.isEmpty) return;
    final traditionIndex = _steps.indexOf(OnboardingStep.tradition);
    if (ref.read(onboardingProvider).currentPage > traditionIndex) return;
    final steps = ref.read(onboardingStepsProvider(true));
    if (!mounted) {
      _setSteps(steps);
      return;
    }
    setState(() => _setSteps(steps));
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
        onNext: _nextFrom(page),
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
