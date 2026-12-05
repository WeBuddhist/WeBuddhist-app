import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_pecha/core/di/core_providers.dart';
import 'package:flutter_pecha/core/error/failures.dart';
import 'package:flutter_pecha/core/l10n/generated/app_localizations.dart';
import 'package:flutter_pecha/features/calendar/data/kharag_tibetan_calendar_service.dart';
import 'package:flutter_pecha/features/calendar/domain/entities/tibetan_calendar_day.dart';
import 'package:flutter_pecha/features/calendar/domain/models/calendar_event.dart';
import 'package:flutter_pecha/features/calendar/domain/repositories/calendar_repository.dart';
import 'package:flutter_pecha/features/calendar/presentation/providers/calendar_event_sources_providers.dart';
import 'package:flutter_pecha/features/calendar/presentation/providers/tibetan_calendar_providers.dart';
import 'package:flutter_pecha/core/network/network_info.dart';
import 'package:flutter_pecha/features/calendar/presentation/screens/calendar_astrology_screen.dart';
import 'package:flutter_pecha/features/calendar/presentation/screens/tibetan_calendar_screen.dart';
import 'package:flutter_pecha/features/calendar/domain/models/calendar_type.dart';
import 'package:flutter_pecha/features/calendar/presentation/providers/calendar_type_providers.dart';
import 'package:flutter_pecha/features/calendar/presentation/widgets/calendar_day_cell.dart';
import 'package:flutter_pecha/features/calendar/presentation/widgets/choose_calendar_sheet.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:intl/intl.dart';
import 'package:flutter_pecha/core/cache/screen_cache/screen_cache_source.dart';

/// Fails every request: the month can't load and nothing is saved.
class _OfflineCalendarRepository implements CalendarRepository {
  @override
  Future<Either<Failure, List<TibetanCalendarDay>>> getMonth(
    int year,
    int month,
  ) async => const Left(NetworkFailure('offline test'));

  @override
  Future<Either<Failure, TibetanCalendarDay>> getToday() async =>
      const Left(NetworkFailure('offline test'));

  @override
  Stream<Either<Failure, List<TibetanCalendarDay>>> watchMonth(
    int year,
    int month,
  ) => Stream.fromFuture(getMonth(year, month));

  @override
  Future<Either<Failure, List<TibetanCalendarDay>>> refreshMonth(
    int year,
    int month,
  ) => getMonth(year, month);

  @override
  Stream<Either<Failure, TibetanCalendarDay>> watchToday() =>
      Stream.fromFuture(getToday());
  @override
  ScreenCacheSource<List<TibetanCalendarDay>>? monthSource(
    int year,
    int month,
  ) => null;

  @override
  ScreenCacheSource<TibetanCalendarDay>? todaySource() => null;
}

/// Serves every month from the local engine, as the backend would (minus the
/// observances), so the screen has its data.
class _EngineCalendarRepository extends _OfflineCalendarRepository {
  _EngineCalendarRepository({this.days});

  /// Overrides what a month returns, e.g. an empty month.
  final List<TibetanCalendarDay>? days;

  @override
  Future<Either<Failure, List<TibetanCalendarDay>>> getMonth(
    int year,
    int month,
  ) async {
    const service = KharagTibetanCalendarService();
    return Right(
      days ??
          [
            for (var d = 1; d <= DateTime(year, month + 1, 0).day; d++)
              TibetanCalendarDay.fromEngine(DateTime(year, month, d), service),
          ],
    );
  }
}

/// A month that never arrives: the screen stays loading.
class _PendingCalendarRepository extends _OfflineCalendarRepository {
  @override
  Future<Either<Failure, List<TibetanCalendarDay>>> getMonth(
    int year,
    int month,
  ) => Completer<Either<Failure, List<TibetanCalendarDay>>>().future;
}

class _FakeNetworkInfo implements NetworkInfo {
  _FakeNetworkInfo({required this.isOnline});

  @override
  final bool isOnline;

  @override
  Future<bool> checkConnectivity() async => isOnline;

  @override
  Stream<bool> get onConnectivityChanged => const Stream.empty();
}

void main() {
  const service = KharagTibetanCalendarService();

  setUpAll(() async {
    await initializeDateFormatting('en');
  });

  Future<ProviderContainer> pumpScreen(
    WidgetTester tester, {
    CalendarRepository? repository,
    bool online = true,
    Widget home = const TibetanCalendarScreen(),
  }) async {
    final container = ProviderContainer(
      overrides: [
        calendarRepositoryForTypeProvider.overrideWith(
          (ref, type) => repository ?? _EngineCalendarRepository(),
        ),
        networkInfoProvider.overrideWithValue(
          _FakeNetworkInfo(isOnline: online),
        ),
        calendarViewerProvider.overrideWithValue((
          id: null,
          name: null,
          avatarUrl: null,
        )),
      ],
    );
    addTearDown(container.dispose);

    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp(
          locale: const Locale('en'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: home,
        ),
      ),
    );
    // Let the post-frame today-sync run and the overlay future resolve.
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 200));
    return container;
  }

  testWidgets('opens on today: header + month reflect the current date', (
    tester,
  ) async {
    final today = DateTime.now();
    final tib = service.fromWestern(today);

    final container = await pumpScreen(tester);

    // The screen snapped selection/focus to today.
    expect(
      container.read(selectedCalendarDayProvider),
      DateTime(today.year, today.month, today.day),
    );

    // The astrology card: "Day 10 · 10th lunar month · 2153".
    expect(find.text("Today’s astrology"), findsOneWidget);
    expect(find.textContaining('Day ${tib.day}'), findsWidgets);
    expect(find.text(DateFormat.yMMMM('en').format(today)), findsWidgets);
    // No "Today" to go back to while today is showing.
    final todayButton = tester.widget<FilledButton>(
      find.widgetWithText(FilledButton, 'Today'),
    );
    expect(todayButton.onPressed, isNull);
  });

  testWidgets('Today brings the grid back after browsing other months', (
    tester,
  ) async {
    final container = await pumpScreen(tester);
    final now = DateTime.now();
    final thisMonth = DateTime(now.year, now.month, 1);

    // The month arrows and swipes move the grid, not the selected day.
    container.read(focusedCalendarMonthProvider.notifier).state = DateTime(
      now.year,
      now.month + 1,
      1,
    );
    await tester.pump();

    final todayButton = find.widgetWithText(FilledButton, 'Today');
    expect(tester.widget<FilledButton>(todayButton).onPressed, isNotNull);

    await tester.tap(todayButton);
    await tester.pump();
    expect(container.read(focusedCalendarMonthProvider), thisMonth);
    expect(tester.widget<FilledButton>(todayButton).onPressed, isNull);
  });

  testWidgets('current month lists practice days', (tester) async {
    final container = await pumpScreen(tester);
    final month = DateTime(DateTime.now().year, DateTime.now().month, 1);
    final events = container.read(monthEventsProvider(month));
    // Every month has a full or new moon practice day.
    expect(
      events.map((e) => e.observance),
      anyOf(
        contains(TibetanObservance.fullMoon),
        contains(TibetanObservance.newMoon),
      ),
    );
  });

  testWidgets('tap-to-select still updates the header (no re-sync)', (
    tester,
  ) async {
    final container = await pumpScreen(tester);

    // 2025-02-28 is Losar → lunar day 1. Distinct from today's lunar day.
    final picked = DateTime(2025, 2, 28);
    final expected = service.fromWestern(picked);
    container.read(selectedCalendarDayProvider.notifier).state = picked;
    await tester.pump();

    expect(find.text('Astrology'), findsOneWidget);
    expect(find.textContaining('Day ${expected.day}'), findsWidgets);
  });

  testWidgets('changing the focused month updates the grid header', (
    tester,
  ) async {
    final container = await pumpScreen(tester);

    container.read(focusedCalendarMonthProvider.notifier).state = DateTime(
      2025,
      3,
      1,
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 200));

    expect(find.text('March 2025'), findsOneWidget);
  });

  /// The lunar labels the grid shows, e.g. "10" or "M10 1".
  List<String?> lunarLabels(WidgetTester tester) => [
    for (final cell in tester.widgetList<CalendarDayCell>(
      find.byType(CalendarDayCell),
    ))
      cell.lunarLabel,
  ];

  testWidgets('a month that fails with nothing saved shows dates only', (
    tester,
  ) async {
    await pumpScreen(tester, repository: _OfflineCalendarRepository());

    expect(find.text('Couldn’t load the calendar.'), findsOneWidget);
    expect(find.text('Try again'), findsOneWidget);
    // No cards and no lunar days, only the dates.
    expect(find.text('Today’s astrology'), findsNothing);
    expect(lunarLabels(tester), everyElement(isNull));
    expect(find.textContaining('lunar month'), findsNothing);
  });

  testWidgets('while the month loads the grid shows dates only', (
    tester,
  ) async {
    await pumpScreen(tester, repository: _PendingCalendarRepository());

    expect(find.text('Today’s astrology'), findsNothing);
    expect(lunarLabels(tester), everyElement(isNull));
    expect(find.textContaining('lunar month'), findsNothing);
  });

  testWidgets('offline with saved dates: they show, with a toast', (
    tester,
  ) async {
    await pumpScreen(tester, online: false);
    // The month arrives, then its toast builds.
    await tester.pump();

    expect(find.text('You’re offline. Showing saved dates.'), findsOneWidget);
    expect(find.text('Today’s astrology'), findsOneWidget);
    expect(lunarLabels(tester), contains(isNotNull));
  });

  testWidgets('today keeps its outline when selected', (tester) async {
    Future<BoxDecoration> cell({required bool isToday}) async {
      await tester.pumpWidget(
        MaterialApp(
          home: CalendarDayCell(
            gregorianDay: 19,
            lunarLabel: '10',
            isSelected: true,
            isToday: isToday,
          ),
        ),
      );
      return tester.widget<Container>(find.byType(Container).first).decoration
          as BoxDecoration;
    }

    final today = await cell(isToday: true);
    expect(today.border, isNotNull);
    final other = await cell(isToday: false);
    expect(other.border, isNull);
    expect(other.color, isNot(today.color));
  });

  testWidgets('general astrology says when a loaded day has none', (
    tester,
  ) async {
    // The astrology calendar's month loads, but without this day.
    await pumpScreen(
      tester,
      repository: _EngineCalendarRepository(days: const []),
      home: CalendarAstrologyScreen(date: DateTime(2026, 11, 19)),
    );
    await tester.tap(find.text('General astrology'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 200));

    expect(
      find.text('Astrology isn’t available for this day yet.'),
      findsOneWidget,
    );
    expect(find.byType(CircularProgressIndicator), findsNothing);
  });

  testWidgets('choose calendars lists a section per tradition', (tester) async {
    // Tall enough for every row.
    tester.view.physicalSize = const Size(800, 2400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final container = ProviderContainer(
      overrides: [
        calendarViewerProvider.overrideWithValue((
          id: null,
          name: null,
          avatarUrl: null,
        )),
        calendarTypeChoicesProvider.overrideWithValue(
          const AsyncData(fallbackCalendarTraditions),
        ),
      ],
    );
    addTearDown(container.dispose);
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: const MaterialApp(
          locale: Locale('en'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(body: ChooseCalendarSheet()),
        ),
      ),
    );
    await tester.pump();

    final texts = [
      for (final t in tester.widgetList<Text>(find.byType(Text))) t.data,
    ];
    expect(
      texts,
      containsAllInOrder([
        'Vajrayana',
        'Tibetan (Phugpa) (default)',
        'Theravada',
        'Maha Nikaya (default)',
        'Myanmar',
        'Mahayana',
        'Chinese (default)',
      ]),
    );
  });

  test('the day before steps by calendar day across clock changes', () {
    // Run with TZ=Europe/Berlin: 24 hours before 30 Mar 2026 is 28 Mar 23:00.
    expect(previousDay(DateTime(2026, 3, 30)), DateTime(2026, 3, 29));
    expect(previousDay(DateTime(2026, 10, 26)), DateTime(2026, 10, 25));
    expect(previousDay(DateTime(2026, 3, 1)), DateTime(2026, 2, 28));
  });
}
