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

GroupPractice _practice(String id, String title) => GroupPractice(
  type: GroupPracticeType.accumulator,
  groupName: 'Compassionate Youth Association',
  accumulator: GroupAccumulator(
    id: id,
    presetAccumulatorId: 'preset-$id',
    groupId: 'g1',
    title: title,
    targetCount: 100000,
    totalCount: 2500,
  ),
);

final _practices = [
  _practice('a1', 'Tara'),
  _practice('a2', 'The 21 Taras for the Welfare of All Beings everywhere'),
];

Future<void> _pump(
  WidgetTester tester, {
  required TextScaler scaler,
  required String language,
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
            child: PracticeSpaceAccumulatorRail(practices: _practices),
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
    }
  }
}
