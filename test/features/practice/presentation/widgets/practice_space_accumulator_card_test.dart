import 'package:flutter/material.dart';
import 'package:flutter_pecha/core/error/failures.dart';
import 'package:flutter_pecha/core/l10n/generated/app_localizations.dart';
import 'package:flutter_pecha/features/group_profile/domain/entities/group_accumulator.dart';
import 'package:flutter_pecha/features/group_profile/domain/entities/group_practice.dart';
import 'package:flutter_pecha/features/group_profile/presentation/providers/group_accumulator_providers.dart';
import 'package:flutter_pecha/features/practice/presentation/widgets/practice_space_cards.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';

/// The accumulator as the practices feed lists it: no total, unless
/// [listTotal] says the feed sent one.
GroupAccumulator _listed({int? listTotal, int targetCount = 108}) =>
    GroupAccumulator(
      id: 'acc-1',
      presetAccumulatorId: 'preset-1',
      groupId: 'group-1',
      title: 'Green Tara mantra',
      targetCount: targetCount,
      totalCount: listTotal,
    );

GroupAccumulatorDetail _detail(int totalCount) => GroupAccumulatorDetail(
  id: 'acc-1',
  presetAccumulatorId: 'preset-1',
  groupId: 'group-1',
  title: 'Green Tara mantra',
  targetCount: 108,
  totalCount: totalCount,
);

/// Pumps the card; returns how many times the detail was asked for.
Future<int Function()> _pump(
  WidgetTester tester, {
  required GroupAccumulator accumulator,
  required GroupAccumulatorDetailNotifier Function() detail,
}) async {
  var detailReads = 0;
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        groupAccumulatorDetailProvider.overrideWith(() {
          detailReads++;
          return detail();
        }),
      ],
      child: MaterialApp(
        locale: const Locale('en'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: PracticeSpaceAccumulatorCard(
            practice: GroupPractice(
              type: GroupPracticeType.accumulator,
              groupName: 'Compassionate Youth Association',
              accumulator: accumulator,
            ),
            accumulator: accumulator,
          ),
        ),
      ),
    ),
  );
  await tester.pump();
  return () => detailReads;
}

double? _barValue(WidgetTester tester) =>
    tester
        .widget<LinearProgressIndicator>(find.byType(LinearProgressIndicator))
        .value;

void main() {
  group('PracticeSpaceAccumulatorCard total', () {
    testWidgets("shows the detail's total when the list sends none", (
      tester,
    ) async {
      await _pump(
        tester,
        accumulator: _listed(),
        detail:
            () => GroupAccumulatorDetailNotifier.fixed(Right(_detail(3188))),
      );

      expect(find.text('3,188 / 108'), findsOneWidget);
      expect(find.text('100%'), findsOneWidget);
      expect(find.text('0 / 108'), findsNothing);
      expect(_barValue(tester), 1);
    });

    testWidgets('shows no numbers while the detail loads', (tester) async {
      await _pump(
        tester,
        accumulator: _listed(),
        detail: GroupAccumulatorDetailNotifier.pending,
      );

      expect(find.text('0 / 108'), findsNothing);
      expect(find.text('0%'), findsNothing);
      expect(_barValue(tester), 0);
    });

    testWidgets('shows no numbers when the detail fails', (tester) async {
      await _pump(
        tester,
        accumulator: _listed(),
        detail:
            () => GroupAccumulatorDetailNotifier.fixed(
              const Left(NetworkFailure('offline')),
            ),
      );

      expect(find.text('0 / 108'), findsNothing);
      expect(find.text('0%'), findsNothing);
      expect(_barValue(tester), 0);
    });

    testWidgets('an exact ratio keeps its percent', (tester) async {
      await _pump(
        tester,
        accumulator: _listed(targetCount: 100),
        detail: () => GroupAccumulatorDetailNotifier.fixed(Right(_detail(29))),
      );

      expect(find.text('29 / 100'), findsOneWidget);
      expect(find.text('29%'), findsOneWidget);
    });

    testWidgets('a real zero from the detail is shown as zero', (tester) async {
      await _pump(
        tester,
        accumulator: _listed(),
        detail: () => GroupAccumulatorDetailNotifier.fixed(Right(_detail(0))),
      );

      expect(find.text('0 / 108'), findsOneWidget);
      expect(find.text('0%'), findsOneWidget);
    });

    testWidgets("shows the list's total while the detail loads", (
      tester,
    ) async {
      await _pump(
        tester,
        accumulator: _listed(listTotal: 54),
        detail: GroupAccumulatorDetailNotifier.pending,
      );

      expect(find.text('54 / 108'), findsOneWidget);
      expect(find.text('50%'), findsOneWidget);
    });

    testWidgets("prefers the detail's total over an older list total", (
      tester,
    ) async {
      // The page shows the detail, which a chant refreshes; the list can
      // be minutes old.
      await _pump(
        tester,
        accumulator: _listed(listTotal: 54),
        detail: () => GroupAccumulatorDetailNotifier.fixed(Right(_detail(81))),
      );

      expect(find.text('81 / 108'), findsOneWidget);
      expect(find.text('75%'), findsOneWidget);
      expect(find.text('54 / 108'), findsNothing);
    });

    testWidgets('without a target shows no bar and asks for nothing', (
      tester,
    ) async {
      final detailReads = await _pump(
        tester,
        accumulator: _listed(targetCount: 0),
        detail:
            () => GroupAccumulatorDetailNotifier.fixed(Right(_detail(3188))),
      );

      expect(find.byType(LinearProgressIndicator), findsNothing);
      expect(detailReads(), 0);
    });
  });
}
