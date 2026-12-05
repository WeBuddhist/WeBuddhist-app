import 'package:flutter/material.dart';
import 'package:flutter_pecha/core/analytics/analytics_events.dart';
import 'package:flutter_pecha/core/error/failures.dart';
import 'package:flutter_pecha/core/l10n/generated/app_localizations.dart';
import 'package:flutter_pecha/features/group_profile/domain/entities/group_event.dart';
import 'package:flutter_pecha/features/group_profile/domain/repositories/group_profile_repository.dart';
import 'package:flutter_pecha/features/group_profile/presentation/providers/group_profile_providers.dart';
import 'package:flutter_pecha/features/onboarding/presentation/providers/onboarding_live_events_provider.dart';
import 'package:flutter_pecha/features/onboarding/presentation/screens/onboarding_screen_live_events.dart';
import 'package:flutter_pecha/features/onboarding/presentation/utils/onboarding_analytics.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';

import '../../../../core/analytics/recording_analytics_service.dart';

/// Records joins; answers with [result].
class _JoinRepository extends Fake implements GroupProfileRepositoryInterface {
  _JoinRepository(this.result);

  final Either<Failure, void> result;
  final List<String> joined = [];
  final List<GroupEventParticipationType?> types = [];

  @override
  Future<Either<Failure, void>> joinGroupEvent(
    String eventId, {
    GroupEventParticipationType? participationType,
  }) async {
    joined.add(eventId);
    types.add(participationType);
    return result;
  }
}

void main() {
  const events = [
    GroupEvent(
      id: 'e1',
      groupId: 'g1',
      title: 'Tara Puja',
      groupName: 'Sangha',
    ),
    GroupEvent(id: 'e2', groupId: 'g2', title: 'Medicine Buddha'),
  ];

  late RecordingAnalyticsService analytics;
  late List<String> completedWith;
  late int continues;

  setUp(() {
    analytics = RecordingAnalyticsService();
    completedWith = [];
    continues = 0;
  });

  Future<void> pumpScreen(
    WidgetTester tester, {
    required List<GroupEvent> live,
    required _JoinRepository repository,
    bool completes = true,
  }) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          onboardingLiveEventsProvider.overrideWith((ref) async => live),
          groupProfileRepositoryProvider.overrideWithValue(repository),
          onboardingAnalyticsProvider.overrideWithValue(
            OnboardingAnalytics(analytics),
          ),
        ],
        child: MaterialApp(
          locale: const Locale('en'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: OnboardingScreenLiveEvents(
            onContinue: () => continues++,
            onBack: () {},
            onEventJoined: (eventId) async {
              completedWith.add(eventId);
              return completes;
            },
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('lists the live events with a LIVE badge', (tester) async {
    await pumpScreen(
      tester,
      live: events,
      repository: _JoinRepository(const Right(null)),
    );

    expect(find.text('Tara Puja'), findsOneWidget);
    expect(find.text('Medicine Buddha'), findsOneWidget);
    expect(find.text('Sangha'), findsOneWidget);
    expect(find.text('LIVE'), findsNWidgets(2));
  });

  testWidgets('tapping an event joins it, then completes onboarding', (
    tester,
  ) async {
    final repository = _JoinRepository(const Right(null));
    await pumpScreen(tester, live: events, repository: repository);

    await tester.tap(find.text('Medicine Buddha'));
    await tester.pumpAndSettle();

    expect(repository.joined, ['e2']);
    // No type: the backend or the event page settles how the user attends.
    expect(repository.types, [null]);
    expect(completedWith, ['e2']);
    expect(analytics.eventNames, [AnalyticsEvents.onboardingLiveEventSelected]);
    expect(analytics.events.single.properties, {
      'event_id': 'e2',
      'position': 1,
      'item_count': 2,
    });
  });

  testWidgets('a failed join stays on the page and says so', (tester) async {
    final repository = _JoinRepository(
      const Left(NetworkFailure('No internet connection')),
    );
    await pumpScreen(tester, live: events, repository: repository);

    await tester.tap(find.text('Tara Puja'));
    await tester.pumpAndSettle();

    expect(repository.joined, ['e1']);
    expect(completedWith, isEmpty);
    expect(analytics.events, isEmpty);
    expect(
      find.text("Couldn't join this event. Please try again."),
      findsOneWidget,
    );
  });

  testWidgets('a join that cannot complete onboarding shows an error', (
    tester,
  ) async {
    await pumpScreen(
      tester,
      live: events,
      repository: _JoinRepository(const Right(null)),
      completes: false,
    );

    await tester.tap(find.text('Tara Puja'));
    await tester.pumpAndSettle();

    expect(completedWith, ['e1']);
    expect(find.text('Something went wrong. Please try again'), findsOneWidget);
  });

  testWidgets('with nothing live it says so and Continue still works', (
    tester,
  ) async {
    await pumpScreen(
      tester,
      live: const [],
      repository: _JoinRepository(const Right(null)),
    );

    expect(
      find.text(
        'No events are live right now. You can find events later in Connect.',
      ),
      findsOneWidget,
    );

    await tester.tap(find.text('Continue'));
    await tester.pump();

    expect(continues, 1);
  });
}
