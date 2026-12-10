import 'package:flutter/material.dart';
import 'package:flutter_pecha/core/l10n/generated/app_localizations.dart';
import 'package:flutter_pecha/core/theme/app_theme.dart';
import 'package:flutter_pecha/features/group_profile/domain/entities/group_accumulator.dart';
import 'package:flutter_pecha/features/group_profile/domain/entities/group_practice.dart';
import 'package:flutter_pecha/features/practice/presentation/widgets/practice_space_cards.dart';
import 'package:flutter_pecha/features/practice/presentation/widgets/practice_spaces_section.dart';
import 'package:flutter_test/flutter_test.dart';

/// Android 14+ style scaling: small text doubles, large text grows less.
class _NonlinearScaler extends TextScaler {
  const _NonlinearScaler();

  @override
  double scale(double fontSize) =>
      fontSize <= 12 ? fontSize * 2 : 24 + (fontSize - 12) * 1.3;

  @override
  // ignore: deprecated_member_use
  double get textScaleFactor => 2;
}

GroupPractice _practice(
  String id,
  String title, {
  String? groupName = 'Compassionate Youth Association',
  int target = 100000,
  int total = 2500,
  DateTime? endDate,
}) => GroupPractice(
  type: GroupPracticeType.accumulator,
  groupName: groupName,
  accumulator: GroupAccumulator(
    id: id,
    presetAccumulatorId: 'preset-$id',
    groupId: 'g1',
    title: title,
    targetCount: target,
    totalCount: total,
    endDate: endDate,
  ),
);

final _practices = [
  _practice('a1', 'Tara'),
  _practice('a2', 'The 21 Taras for the Welfare of All Beings everywhere'),
];

/// One of each card shape a row can mix: no space name, no target (no
/// progress or count), a date badge, a long title, a large count.
final _mixed = [
  _practice('m1', 'Tara'),
  _practice('m2', 'Medicine Buddha', groupName: null),
  _practice('m3', 'Open practice with no target', target: 0),
  _practice(
    'm4',
    '10,000,000 Mani Mantras for His Holiness the Dalai Lama long life',
    target: 10000000,
    total: 9876543,
    endDate: DateTime(2026, 9, 30),
  ),
  _practice('m5', 'Vajrasattva', groupName: '', total: 100000),
];

Future<void> _pump(
  WidgetTester tester, {
  required TextScaler scaler,
  required String language,
  List<GroupPractice>? practices,
}) async {
  final locale = Locale(language);
  await tester.pumpWidget(
    MaterialApp(
      locale: locale,
      theme: AppTheme.lightTheme(locale),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: MediaQuery(
        data: MediaQueryData(size: const Size(400, 900), textScaler: scaler),
        child: Scaffold(
          body: SingleChildScrollView(
            child: PracticeSpaceAccumulatorRail(
              practices: practices ?? _practices,
            ),
          ),
        ),
      ),
    ),
  );
  await tester.pump();
}

Rect _countRect(WidgetTester tester, Finder card) => tester.getRect(
  find.descendant(of: card, matching: find.textContaining(' / ')),
);

void main() {
  test('the skeleton is about 233 at 1x and grows with text size', () {
    final atOne = PracticeSpaceAccumulatorCard.skeletonRailHeight(
      TextScaler.noScaling,
    );
    expect(atOne, closeTo(233, 1));
    expect(
      PracticeSpaceAccumulatorCard.skeletonRailHeight(const _NonlinearScaler()),
      greaterThan(atOne + 60),
    );
  });

  const scalers = <String, TextScaler>{
    '1x': TextScaler.noScaling,
    '2x': TextScaler.linear(2),
    '3x': TextScaler.linear(3),
    'nonlinear 2x': _NonlinearScaler(),
  };

  for (final language in ['en', 'bo']) {
    for (final entry in scalers.entries) {
      testWidgets('the count shows in full at ${entry.key} ($language)', (
        tester,
      ) async {
        await _pump(tester, scaler: entry.value, language: language);
        expect(tester.takeException(), isNull);

        final cards = find.byType(PracticeSpaceAccumulatorCard);
        expect(cards, findsNWidgets(2));
        final short = tester.getRect(cards.at(0));
        final long = tester.getRect(cards.at(1));

        // Both counts sit inside their cards: nothing is clipped.
        for (final i in [0, 1]) {
          final card = tester.getRect(cards.at(i));
          final count = _countRect(tester, cards.at(i));
          expect(count.bottom, lessThanOrEqualTo(card.bottom));
          expect(count.top, greaterThanOrEqualTo(card.top));
        }

        // Cards share a height and line up their counts.
        expect(short.height, long.height);
        expect(
          _countRect(tester, cards.at(0)).top,
          _countRect(tester, cards.at(1)).top,
        );
      });

      testWidgets('a row of mixed cards fits at ${entry.key} ($language)', (
        tester,
      ) async {
        await _pump(
          tester,
          scaler: entry.value,
          language: language,
          practices: _mixed,
        );
        expect(tester.takeException(), isNull);

        final cards = find.byType(PracticeSpaceAccumulatorCard);
        expect(cards, findsNWidgets(_mixed.length));
        final rects = [
          for (var i = 0; i < _mixed.length; i++) tester.getRect(cards.at(i)),
        ];

        // One height for the row, and the row is as tall as its cards.
        for (final rect in rects) {
          expect(rect.height, rects.first.height);
        }
        expect(
          tester.getSize(find.byType(PracticeSpaceAccumulatorRail)).height,
          rects.first.height,
        );

        // Every card with a target shows its count inside the card, and the
        // counts sit on one line across the row.
        final countTops = <double>[];
        for (var i = 0; i < _mixed.length; i++) {
          if (_mixed[i].accumulator!.targetCount <= 0) continue;
          final count = _countRect(tester, cards.at(i));
          expect(count.top, greaterThanOrEqualTo(rects[i].top));
          expect(count.bottom, lessThanOrEqualTo(rects[i].bottom));
          countTops.add(count.top);
        }
        expect(countTops, hasLength(4));
        for (final top in countTops) {
          expect(top, countTops.first);
        }

        // The row scrolls to its last card, which ends at the 16 px gutter.
        final screenWidth = tester.getSize(find.byType(Scaffold)).width;
        await tester.drag(
          find.byType(PracticeSpaceAccumulatorRail),
          const Offset(-3000, 0),
        );
        await tester.pumpAndSettle();
        final last = tester.getRect(cards.last);
        expect(last.right, screenWidth - 16);
        expect(last.left, greaterThanOrEqualTo(0));
      });
    }
  }
}
