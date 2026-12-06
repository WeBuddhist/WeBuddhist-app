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
import 'package:flutter_pecha/features/onboarding/presentation/widgets/onboarding_progress_bar.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:timezone/data/latest.dart' as tz;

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
  late int fetches;
  late DateTime clock;

  setUpAll(tz.initializeTimeZones);

  setUp(() {
    analytics = RecordingAnalyticsService();
    completedWith = [];
    continues = 0;
    fetches = 0;
    clock = DateTime.utc(2026, 12, 5, 10);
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
          onboardingLiveEventsProvider.overrideWith((ref) async {
            fetches++;
            return live;
          }),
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
            now: () => clock,
            onEventJoined: (event) async {
              completedWith.add(event.id);
              return completes;
            },
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('shows the design copy, live events and no progress bar', (
    tester,
  ) async {
    await pumpScreen(
      tester,
      live: events,
      repository: _JoinRepository(const Right(null)),
    );

    expect(find.text('Tara Puja'), findsOneWidget);
    expect(find.text('Medicine Buddha'), findsOneWidget);
    expect(find.text('Sangha'), findsOneWidget);
    // Neither test event has dates, so the line is just the marker.
    expect(find.text('Live now'), findsNWidgets(2));
    expect(find.text('Ongoing Events:'), findsOneWidget);
    expect(find.text('Tap an event to join.'), findsOneWidget);
    expect(find.text('Maybe later'), findsOneWidget);
    expect(find.byType(OnboardingProgressBar), findsNothing);
  });

  testWidgets('tapping an event joins it, then completes onboarding', (
    tester,
  ) async {
    final repository = _JoinRepository(const Right(null));
    await pumpScreen(tester, live: events, repository: repository);

    await tester.tap(find.text('Medicine Buddha'));
    await tester.pumpAndSettle();

    expect(repository.joined, ['e2']);
    // Format unknown: the backend or the event page settles how the user
    // attends.
    expect(repository.types, [null]);
    expect(completedWith, ['e2']);
    expect(analytics.eventNames, [AnalyticsEvents.onboardingLiveEventSelected]);
    expect(analytics.events.single.properties, {
      'event_id': 'e2',
      'position': 1,
      'item_count': 2,
    });
  });

  testWidgets('a hybrid event is joined online, for Practice online', (
    tester,
  ) async {
    final repository = _JoinRepository(const Right(null));
    await pumpScreen(
      tester,
      live: const [
        GroupEvent(
          id: 'e3',
          groupId: 'g3',
          title: 'Tipitaka Chanting',
          eventFormat: 'hybrid',
        ),
      ],
      repository: repository,
    );

    await tester.tap(find.text('Tipitaka Chanting'));
    await tester.pumpAndSettle();

    expect(repository.types, [GroupEventParticipationType.online]);
    expect(completedWith, ['e3']);
  });

  test(
    'online and hybrid events are joined online; others without a format',
    () {
      GroupEvent withFormat(String? format) =>
          GroupEvent(id: 'e', groupId: 'g', eventFormat: format);

      expect(onboardingJoinsOnline(withFormat('online')), isTrue);
      expect(onboardingJoinsOnline(withFormat('hybrid')), isTrue);
      expect(onboardingJoinsOnline(withFormat('offline')), isFalse);
      expect(onboardingJoinsOnline(withFormat(null)), isFalse);
    },
  );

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

  testWidgets('with nothing live it says so and Maybe later still works', (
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

    await tester.tap(find.text('Maybe later'));
    await tester.pump();

    expect(continues, 1);
  });

  testWidgets('fetches the list again once the page is on screen', (
    tester,
  ) async {
    await pumpScreen(
      tester,
      live: events,
      repository: _JoinRepository(const Right(null)),
    );

    expect(fetches, 2);
  });

  testWidgets('leaves out an event that ended after it was fetched', (
    tester,
  ) async {
    await pumpScreen(
      tester,
      live: [
        ...events,
        GroupEvent(
          id: 'e3',
          groupId: 'g3',
          title: 'Ended puja',
          endDate: DateTime.utc(2026, 12, 5, 9),
        ),
      ],
      repository: _JoinRepository(const Right(null)),
    );

    expect(find.text('Ended puja'), findsNothing);
    expect(find.text('Tara Puja'), findsOneWidget);
  });

  testWidgets('does not join an event whose window closed after it was drawn', (
    tester,
  ) async {
    final repository = _JoinRepository(const Right(null));
    await pumpScreen(
      tester,
      live: const [
        GroupEvent(
          id: 'e1',
          groupId: 'g1',
          title: 'Morning puja',
          timezone: 'UTC',
          startTime: '09:00',
          endTime: '11:00',
        ),
      ],
      repository: repository,
    );
    expect(find.text('Morning puja'), findsOneWidget);

    clock = DateTime.utc(2026, 12, 5, 11, 30);
    await tester.tap(find.text('Morning puja'));
    await tester.pumpAndSettle();

    expect(repository.joined, isEmpty);
    expect(completedWith, isEmpty);
    expect(find.text('The live session has ended'), findsOneWidget);
    expect(find.text('Morning puja'), findsNothing);
  });
}
