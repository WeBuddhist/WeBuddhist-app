import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_pecha/core/l10n/generated/app_localizations.dart';
import 'package:flutter_pecha/core/utils/local_storage_service.dart';
import 'package:flutter_pecha/features/plans/presentation/widgets/plan_inline_markdown_view.dart';
import 'package:flutter_pecha/features/plans/presentation/widgets/plan_small_text_syntax.dart';
import 'package:flutter_pecha/features/texts/data/models/segment_detail_with_text.dart';
import 'package:flutter_pecha/features/texts/presentation/providers/use_case_providers.dart';
import 'package:flutter_pecha/features/texts/presentation/widgets/segment_drawer.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:markdown/markdown.dart' as md;

import '../../../reader/fakes/fake_local_storage.dart';

const double _fontSize = 20;

// Figma text reader design (node 23474:5576).
const double _smallSize = _fontSize * 0.875;
const double _smallSizeTibetan = _fontSize * 0.8;

Future<void> _pump(
  WidgetTester tester,
  String content, {
  Brightness brightness = Brightness.light,
  Locale locale = const Locale('en'),
}) {
  return tester.pumpWidget(
    ProviderScope(
      overrides: [
        localStorageServiceProvider.overrideWithValue(FakeLocalStorage()),
        segmentDetailProvider('seg-1').overrideWith(
          (ref) async => const SegmentDetailWithText(
            id: 'seg-1',
            content: 'Passage',
            textTitle: 'A text',
          ),
        ),
      ],
      child: MaterialApp(
        theme: ThemeData(brightness: brightness),
        locale: locale,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: SingleChildScrollView(
            child: PlanInlineMarkdownView(
              content: content,
              fontSize: _fontSize,
            ),
          ),
        ),
      ),
    ),
  );
}

/// Every leaf text span drawn, with its fully merged style.
List<(String, TextStyle)> _leafSpans(WidgetTester tester) {
  final leaves = <(String, TextStyle)>[];
  void walk(InlineSpan span, TextStyle inherited) {
    if (span is! TextSpan) return;
    final style = inherited.merge(span.style);
    if (span.text != null && span.text!.isNotEmpty) {
      leaves.add((span.text!, style));
    }
    for (final child in span.children ?? const <InlineSpan>[]) {
      walk(child, style);
    }
  }

  for (final widget in tester.widgetList<SelectableText>(
    find.byType(SelectableText),
  )) {
    final span = widget.textSpan;
    if (span != null) walk(span, widget.style ?? const TextStyle());
  }
  return leaves;
}

TextStyle _styleOf(WidgetTester tester, String text) =>
    _leafSpans(tester).firstWhere((leaf) => leaf.$1 == text).$2;

/// The tap recognizer on the span drawing exactly [text].
TapGestureRecognizer? _recognizerOf(WidgetTester tester, String text) {
  TapGestureRecognizer? found;
  for (final widget in tester.widgetList<SelectableText>(
    find.byType(SelectableText),
  )) {
    widget.textSpan?.visitChildren((span) {
      if (span is TextSpan && span.text == text) {
        found = span.recognizer as TapGestureRecognizer?;
      }
      return true;
    });
  }
  return found;
}

/// Taps the middle of [text] where it is drawn.
Future<void> _tapText(WidgetTester tester, String text) async {
  final editable =
      tester
          .stateList<EditableTextState>(find.byType(EditableText))
          .firstWhere((state) => state.textEditingValue.text.contains(text))
          .renderEditable;
  final start = editable.plainText.indexOf(text);
  final box =
      editable
          .getBoxesForSelection(
            TextSelection(baseOffset: start, extentOffset: start + text.length),
          )
          .first;
  await tester.tapAt(editable.localToGlobal(box.toRect().center));
}

String _allText(WidgetTester tester) =>
    _leafSpans(tester).map((leaf) => leaf.$1).join();

void main() {
  group('SmallTextSyntax', () {
    List<md.Node> parse(String src) =>
        md.Document(inlineSyntaxes: [SmallTextSyntax()]).parseInline(src);

    List<String> smallTexts(String src) => [
      for (final node in parse(src))
        if (node is md.Element && node.tag == planSmallTag) node.textContent,
    ];

    test('turns <small> into a small element holding the raw inner text', () {
      expect(smallTexts('Recite <small>three times</small>.'), ['three times']);
      expect(smallTexts('<small>**slowly** now</small>'), ['**slowly** now']);
    });

    test('ignores case and handles two tags on one line', () {
      expect(smallTexts('<SMALL>a</SMALL> and <small>b</small>'), ['a', 'b']);
    });

    test('leaves an unclosed tag alone', () {
      expect(smallTexts('<small>open'), isEmpty);
    });
  });

  group('PlanInlineMarkdownView yigchung', () {
    /// The body text colour at 80% opacity.
    Color smallColor(WidgetTester tester) => Theme.of(
      tester.element(find.byType(PlanInlineMarkdownView)),
    ).colorScheme.onSurface.withValues(alpha: 0.8);

    testWidgets('draws <small> text small, faded and italic in English', (
      tester,
    ) async {
      await _pump(tester, 'Recite <small>three times</small>, then rest.');

      expect(_allText(tester), 'Recite three times, then rest.');
      final small = _styleOf(tester, 'three times');
      expect(small.fontSize, _smallSize);
      expect(small.color, smallColor(tester));
      expect(small.fontStyle, FontStyle.italic);
      expect(_styleOf(tester, 'Recite ').fontSize, _fontSize);
    });

    testWidgets('draws Tibetan yigchung at 0.8 and upright', (tester) async {
      await _pump(
        tester,
        'སྐྱབས་འགྲོ་ <small>ལན་གསུམ།</small>',
        locale: const Locale('bo'),
      );

      final small = _styleOf(tester, 'ལན་གསུམ།');
      expect(small.fontSize, _smallSizeTibetan);
      expect(small.fontStyle, FontStyle.normal);
      expect(small.color, smallColor(tester));
    });

    for (final (language, small) in [('zh', '三遍'), ('hi', '३ बार')]) {
      testWidgets('keeps $language yigchung upright', (tester) async {
        await _pump(
          tester,
          'x <small>$small</small>',
          locale: Locale(language),
        );

        expect(_styleOf(tester, small).fontSize, _smallSize);
        expect(_styleOf(tester, small).fontStyle, FontStyle.normal);
      });
    }

    // A content language without a UI translation (`tib`, `ja`) leaves the UI
    // in English: the style must follow the text, not the UI language.
    testWidgets('styles Tibetan content as Tibetan under an English UI', (
      tester,
    ) async {
      await _pump(tester, 'སྐྱབས་འགྲོ་ <small>ལན་གསུམ།</small>');

      final small = _styleOf(tester, 'ལན་གསུམ།');
      expect(small.fontSize, _smallSizeTibetan);
      expect(small.fontStyle, FontStyle.normal);
    });

    testWidgets('keeps Japanese content upright under an English UI', (
      tester,
    ) async {
      await _pump(tester, '帰依 <small>三回唱える</small>');

      expect(_styleOf(tester, '三回唱える').fontStyle, FontStyle.normal);
    });

    testWidgets('keeps Tibetan with a Latin aside upright', (tester) async {
      await _pump(tester, 'x <small>ལན་གསུམ། (3x)</small>');

      final small = _styleOf(tester, 'ལན་གསུམ། (3x)');
      expect(small.fontSize, _smallSizeTibetan);
      expect(small.fontStyle, FontStyle.normal);
    });

    testWidgets('links inside <small> use outer reference definitions', (
      tester,
    ) async {
      await _pump(
        tester,
        'Read <small>the [guide][ref]</small>.\n\n[ref]: https://example.com',
      );

      expect(_allText(tester), 'Read the guide.');
      final link = _styleOf(tester, 'guide');
      expect(link.decoration, TextDecoration.underline);
      expect(link.fontSize, _smallSize);
    });

    testWidgets('fades the dark theme text colour', (tester) async {
      await _pump(tester, '<small>note</small>', brightness: Brightness.dark);

      expect(_styleOf(tester, 'note').color, smallColor(tester));
    });

    testWidgets('bold inside <small> stays small', (tester) async {
      await _pump(tester, '<small>**slowly** now</small>');

      final bold = _styleOf(tester, 'slowly');
      expect(bold.fontWeight, FontWeight.bold);
      expect(bold.fontSize, _smallSize);
      expect(bold.color, smallColor(tester));
    });

    testWidgets('links and code inside <small> stay small', (tester) async {
      await _pump(tester, '<small>a [guide](https://example.com) `x`</small>');

      expect(_allText(tester), 'a guide x');
      final link = _styleOf(tester, 'guide');
      expect(link.fontSize, _smallSize);
      expect(link.decoration, TextDecoration.underline);
      expect(_styleOf(tester, 'x').fontFamily, 'monospace');
    });

    // Only the displayed text picks the style, not hidden link parts.
    for (final content in [
      'x <small>Read [guide][བོད]</small>\n\n[བོད]: https://example.com',
      'x <small>Read [guide](https://example.com/བོད)</small>',
    ]) {
      testWidgets('hidden Tibetan in a link leaves English styling: $content', (
        tester,
      ) async {
        await _pump(tester, content);

        expect(_allText(tester), 'x Read guide');
        final small = _styleOf(tester, 'Read ');
        expect(small.fontSize, _smallSize);
        expect(small.fontStyle, FontStyle.italic);
      });
    }

    // Day 1 TEXT subtasks as dev Studio sends them (series
    // 10c73666-46a1-4bfa-92a3-99f1bc1b10e6), in each plan's language.
    const studioPayloads = [
      (
        'bo',
        'སངས་རྒྱས་ཆོས་དང་ཚོགས་ཀྱི་མཆོག་རྣམས་ལ། །\nབྱང་ཆུབ་བར་དུ་བདག་ནི་སྐྱབས་སུ་མཆི། །\nབདག་གིས་སྦྱིན་སོགས་བགྱིས་པའི་བསོད་ནམས་ཀྱིས། །\nའགྲོ་ལ་ཕན་ཕྱིར་སངས་རྒྱས་འགྲུབ་པར་ཤོག ། །། <small>ལན་གསུམ།</small>',
        'ལན་གསུམ།',
      ),
      (
        'en',
        'In the Buddha, the Dharma, and the Supreme Assembly,\nI take refuge until I attain enlightenment.\nThrough the merit of practicing generosity and so on,\nMay I attain Buddhahood for the benefit of all sentient beings.\n<small>Recite 3 times</small>',
        'Recite 3 times',
      ),
      (
        'zh',
        '诸佛正法贤圣三宝尊，\n从今直至菩提永皈依。\n我以所修施等诸资粮，\n为利有情故愿大觉成。 <small>三遍 / 诵三遍</small>',
        '三遍 / 诵三遍',
      ),
      (
        'hi',
        'बुद्ध, धर्म और श्रेष्ठ संघ में,\nबोधि प्राप्त करने तक मैं शरण लेता हूँ।\nदान आदि पारमिताओं के पुण्य से,\nसमस्त प्राणियों के कल्याण हेतु मैं बुद्धत्व प्राप्त करूँ। <small>३ बार पाठ करें</small>',
        '३ बार पाठ करें',
      ),
    ];
    for (final (language, content, small) in studioPayloads) {
      testWidgets('renders the $language Studio payload', (tester) async {
        await _pump(tester, content, locale: Locale(language));

        expect(_allText(tester), isNot(contains('<small>')));
        expect(_allText(tester), endsWith(small));
        expect(
          _styleOf(tester, small).fontSize,
          language == 'bo' ? _smallSizeTibetan : _smallSize,
        );
        expect(_styleOf(tester, small).color, smallColor(tester));
      });
    }

    testWidgets('an unclosed <small> does not throw', (tester) async {
      await _pump(tester, 'Unclosed tag here: <small>no closing tag');

      expect(tester.takeException(), isNull);
      expect(_allText(tester), contains('no closing tag'));
    });

    const link = 'drawer://segment/seg-1';
    for (final (name, content) in [
      ('a link inside <small>', '<small>See [guide](<$link>)</small>'),
      ('a <small> link label', '[<small>guide</small>](<$link>)'),
      ('a part <small> label', '[See <small>guide</small>](<$link>)'),
      ('a bold <small> label', '[**<small>guide</small>**](<$link>)'),
      (
        'a <small> reference label',
        '[<small>guide</small>][ref]\n\n[ref]: <$link>',
      ),
      (
        'a link in a table',
        '| h |\n|---|\n| <small>[guide](<$link>)</small> |',
      ),
    ]) {
      testWidgets('taps $name', (tester) async {
        await _pump(tester, content);

        expect(_styleOf(tester, 'guide').decoration, TextDecoration.underline);
        final scheme =
            Theme.of(
              tester.element(find.byType(PlanInlineMarkdownView)),
            ).colorScheme;
        expect(_styleOf(tester, 'guide').color, scheme.primary);
        await _tapText(tester, 'guide');
        await tester.pumpAndSettle();
        expect(find.byType(SegmentDrawer), findsOneWidget);
      });
    }

    testWidgets('small text next to a link is not tappable', (tester) async {
      await _pump(
        tester,
        '<small>See [guide](https://example.com) now</small>',
      );

      expect(_recognizerOf(tester, 'guide'), isNotNull);
      expect(_recognizerOf(tester, 'See '), isNull);
      expect(_recognizerOf(tester, ' now'), isNull);
    });

    testWidgets('table text follows the reader font size', (tester) async {
      await _pump(tester, '| h |\n|---|\n| cell **bold** |');

      expect(_styleOf(tester, 'h').fontSize, _fontSize);
      expect(_styleOf(tester, 'cell ').fontSize, _fontSize);
      expect(_styleOf(tester, 'bold').fontSize, _fontSize);
    });

    testWidgets('keeps links tappable after a rebuild', (tester) async {
      const content = '<small>See [guide](https://example.com)</small>';
      await _pump(tester, content);
      await _pump(tester, content, brightness: Brightness.dark);
      await tester.pumpAndSettle();

      expect(_recognizerOf(tester, 'guide'), isNotNull);
    });

    testWidgets('text stays selectable', (tester) async {
      await _pump(tester, 'Recite <small>three times</small>.');

      expect(find.byType(SelectableText), findsWidgets);
    });

    testWidgets('bold in a heading keeps the heading size', (tester) async {
      await _pump(tester, '# Title **bold**');

      // Same style as the heading, so the runs merge into one.
      expect(_styleOf(tester, 'Title bold').fontSize, _fontSize * 1.6);
    });
  });
}
