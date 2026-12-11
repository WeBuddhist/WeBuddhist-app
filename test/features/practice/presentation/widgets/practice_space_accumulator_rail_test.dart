import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_pecha/core/l10n/generated/app_localizations.dart';
import 'package:flutter_pecha/core/theme/app_theme.dart';
import 'package:flutter_pecha/features/group_profile/domain/entities/group_accumulator.dart';
import 'package:flutter_pecha/features/group_profile/domain/entities/group_practice.dart';
import 'package:flutter_pecha/features/group_profile/presentation/providers/group_accumulator_providers.dart';
import 'package:flutter_pecha/features/practice/presentation/widgets/practice_space_cards.dart';
import 'package:flutter_pecha/features/practice/presentation/widgets/practice_spaces_section.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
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
  double width = 400,
  List<String>? fontFamilyFallback,
}) async {
  tester.view.physicalSize = Size(width, 900);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final locale = Locale(language);
  await tester.pumpWidget(
    ProviderScope(
      // No detail loads, so each card shows the total the list sent.
      overrides: [
        groupAccumulatorTotalCountProvider.overrideWith((ref, _) => null),
      ],
      child: MaterialApp(
        locale: locale,
        theme: AppTheme.lightTheme(locale),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: MediaQuery(
          data: MediaQueryData(size: Size(width, 900), textScaler: scaler),
          child: Scaffold(
            body: SingleChildScrollView(
              child: DefaultTextStyle.merge(
                style: TextStyle(fontFamilyFallback: fontFamilyFallback),
                child: PracticeSpaceAccumulatorRail(
                  practices: practices ?? _practices,
                ),
              ),
            ),
          ),
        ),
      ),
    ),
  );
  await tester.pump();
}

/// The rail's cards, without the hidden prototype that sizes it.
final _cards = find.descendant(
  of: find.byType(ListView),
  matching: find.byType(PracticeSpaceAccumulatorCard),
);

Rect _countRect(WidgetTester tester, Finder card) => tester.getRect(
  find.descendant(of: card, matching: find.textContaining(' / ')),
);

/// A font whose lines are taller than the app font's, standing in for
/// whatever the platform falls back to for a script the app font lacks.
const _tallFallback = 'TallFallback';

void main() {
  setUpAll(() async {
    final tall = FontLoader(_tallFallback)
      ..addFont(rootBundle.load('assets/fonts/NotoSerifTibetanWB-Regular.ttf'));
    await tall.load();
  });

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

        final cards = _cards;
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
          // Wide enough that the lazy rail builds every card.
          width: 1700,
        );
        expect(tester.takeException(), isNull);

        final cards = _cards;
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
      });

      testWidgets('the row scrolls to its last card at ${entry.key} '
          '($language)', (tester) async {
        await _pump(
          tester,
          scaler: entry.value,
          language: language,
          practices: _mixed,
        );
        final screenWidth = tester.getSize(find.byType(Scaffold)).width;
        await tester.drag(
          find.byType(PracticeSpaceAccumulatorRail),
          const Offset(-3000, 0),
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);

        // The last card ends at the 16 px gutter, its count inside it.
        final last = find.descendant(
          of: find.byType(ListView),
          matching: find.byWidgetPredicate(
            (w) =>
                w is PracticeSpaceAccumulatorCard &&
                w.accumulator.id == _mixed.last.accumulator!.id,
          ),
        );
        final rect = tester.getRect(last);
        expect(rect.right, screenWidth - 16);
        expect(rect.left, greaterThanOrEqualTo(0));
        expect(_countRect(tester, last).bottom, lessThanOrEqualTo(rect.bottom));
      });
    }
  }

  for (final entry in scalers.entries) {
    testWidgets('a name and title in a taller fallback font keep the count '
        'inside the card at ${entry.key}', (tester) async {
      await _pump(
        tester,
        scaler: entry.value,
        language: 'en',
        fontFamilyFallback: const [_tallFallback],
        practices: [
          _practice('f1', 'Tara'),
          _practice(
            'f2',
            'Tara སྒྲོལ་མ་ཉེར་གཅིག་གི་བསྟོད་པ་ Praises to the 21 Taras སྒྲོལ་མ།',
            groupName: 'Youth བོད་ཀྱི་གཞོན་ནུ།',
          ),
        ],
      );
      expect(tester.takeException(), isNull);

      final cards = _cards;
      final plain = tester.getRect(cards.at(0));
      final mixed = tester.getRect(cards.at(1));
      expect(mixed.height, plain.height);
      expect(
        mixed.bottom,
        lessThanOrEqualTo(
          tester.getRect(find.byType(PracticeSpaceAccumulatorRail)).bottom,
        ),
      );
      expect(_countRect(tester, cards.at(1)).bottom, lessThan(mixed.bottom));
      expect(
        _countRect(tester, cards.at(1)).top,
        _countRect(tester, cards.at(0)).top,
      );
    });
  }

  testWidgets('a search with hundreds of matches builds only what shows', (
    tester,
  ) async {
    await _pump(
      tester,
      scaler: TextScaler.noScaling,
      language: 'en',
      practices: [for (var i = 0; i < 500; i++) _practice('s$i', 'Tara $i')],
    );
    expect(tester.takeException(), isNull);

    // Only the cards on screen and in the cache extent are built.
    expect(_cards.evaluate().length, lessThan(10));
  });
}
