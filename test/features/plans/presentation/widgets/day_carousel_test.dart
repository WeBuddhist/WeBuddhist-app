import 'package:flutter/material.dart';
import 'package:flutter_pecha/core/constants/app_assets.dart';
import 'package:flutter_pecha/features/plans/data/models/plan_days_model.dart';
import 'package:flutter_pecha/features/plans/domain/day_lock.dart';
import 'package:flutter_pecha/features/plans/presentation/widgets/day_carousel.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../../helpers/skip_layout.dart';

final _days = [
  for (var n = 1; n <= 30; n++) PlanDaysModel(id: 'day-$n', dayNumber: n),
];

Widget _harness({required bool skip, required int selectedDay}) {
  return MaterialApp(
    home: Scaffold(
      body: SkipLayout(
        skip: skip,
        child: DayCarousel(
          language: 'en',
          days: _days,
          startDate: DateTime(2026, 1, 1),
          selectedDay: selectedDay,
          onDaySelected: (_) {},
        ),
      ),
    ),
  );
}

double _carouselOffset(WidgetTester tester) {
  return tester
      .state<ScrollableState>(
        find.descendant(
          of: find.byType(DayCarousel),
          matching: find.byType(Scrollable),
        ),
      )
      .position
      .pixels;
}

void main() {
  testWidgets('scrolls to the selected day on open', (tester) async {
    await tester.pumpWidget(_harness(skip: false, selectedDay: 20));
    await tester.pumpAndSettle();

    expect(_carouselOffset(tester), greaterThan(0));
  });

  // Crashlytics a30f692b: the post-frame scroll read maxScrollExtent from a
  // list that had been built but not yet laid out.
  testWidgets('a carousel built before its first layout does not crash, and '
      'scrolls to the selected day once laid out', (tester) async {
    await tester.pumpWidget(_harness(skip: true, selectedDay: 20));
    await tester.pump();
    expect(tester.takeException(), isNull);

    await tester.pumpWidget(_harness(skip: false, selectedDay: 20));
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(_carouselOffset(tester), greaterThan(0));
  });

  testWidgets('changing the day before the first layout does not crash', (
    tester,
  ) async {
    await tester.pumpWidget(_harness(skip: true, selectedDay: 2));
    await tester.pump();
    await tester.pumpWidget(_harness(skip: true, selectedDay: 25));
    await tester.pump();
    expect(tester.takeException(), isNull);

    await tester.pumpWidget(_harness(skip: false, selectedDay: 25));
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(_carouselOffset(tester), greaterThan(0));
  });

  group('author day locks', () {
    // Starts tomorrow, so by the calendar rule every day is still closed.
    final tomorrow = DateTime.now().add(const Duration(days: 1));
    final lockDays = [
      PlanDaysModel(id: 'd1', dayNumber: 1),
      PlanDaysModel(id: 'd2', dayNumber: 2, lockMode: DayLockMode.open),
      PlanDaysModel(id: 'd3', dayNumber: 3, lockMode: DayLockMode.locked),
    ];

    Future<List<int>> pumpAndTapAll(WidgetTester tester) async {
      final tapped = <int>[];
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: DayCarousel(
              language: 'en',
              days: lockDays,
              startDate: tomorrow,
              selectedDay: 2,
              onDaySelected: tapped.add,
              lockFutureDays: true,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      for (final n in [1, 2, 3]) {
        await tester.tap(find.text('$n'));
      }
      return tapped;
    }

    double opacityOf(WidgetTester tester, int dayNumber) =>
        tester
            .widget<Opacity>(
              find.ancestor(
                of: find.text('$dayNumber'),
                matching: find.byType(Opacity),
              ),
            )
            .opacity;

    testWidgets('OPEN opens before its date, LOCKED is greyed but tappable, '
        'a date-locked day is not tappable', (tester) async {
      final tapped = await pumpAndTapAll(tester);

      expect(tapped, [2, 3]);
      expect(opacityOf(tester, 1), lessThan(1));
      expect(opacityOf(tester, 2), 1);
      expect(opacityOf(tester, 3), lessThan(1));
      expect(find.byIcon(AppAssets.lock), findsOneWidget);
    });

    // The list can be out of date while the server already refuses the day.
    testWidgets('a server refusal greys a day the list still shows open', (
      tester,
    ) async {
      final tapped = <int>[];
      final yesterday = DateTime.now().subtract(const Duration(days: 3));
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: DayCarousel(
              language: 'en',
              days: [
                PlanDaysModel(id: 'd1', dayNumber: 1),
                PlanDaysModel(id: 'd2', dayNumber: 2),
              ],
              startDate: yesterday,
              selectedDay: 1,
              onDaySelected: tapped.add,
              lockFutureDays: true,
              serverLocks: const {2: DayLock(mode: DayLockMode.locked)},
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('2'));

      expect(opacityOf(tester, 1), 1);
      expect(opacityOf(tester, 2), lessThan(1));
      expect(find.byIcon(AppAssets.lock), findsOneWidget);
      expect(tapped, [2]);
    });
  });
}
