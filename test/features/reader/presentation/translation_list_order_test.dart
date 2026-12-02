import 'package:flutter_pecha/features/reader/data/models/secondary_reader_state.dart';
import 'package:flutter_pecha/features/reader/presentation/utils/reader_shown_translation.dart';
import 'package:flutter_pecha/features/reader/presentation/widgets/reader_translation/translation_list_order.dart';
import 'package:flutter_pecha/features/texts/data/models/translation/segment_translation.dart';
import 'package:flutter_test/flutter_test.dart';

SegmentTranslation _card(String textId, String language, {String? edition}) {
  return SegmentTranslation(
    textId: textId,
    editionId: edition,
    title: textId,
    language: language,
    segments: const [],
  );
}

void main() {
  test('a matching version sits above the language sections', () {
    final match = _card('wanted', 'en');
    final order = orderTranslations(
      translations: [_card('bo-1', 'bo'), match, _card('en-2', 'en')],
      textLanguage: 'bo',
      translationTextId: 'wanted',
    );

    expect(order.pinned, same(match));
    expect(order.groups.first.key, 'bo');
    expect(order.groups.last.value.map((t) => t.textId), ['en-2']);
  });

  test('only the first card with that text id is pinned', () {
    final first = _card('wanted', 'bo');
    final second = _card('wanted', 'en');
    final order = orderTranslations(
      translations: [first, second],
      textLanguage: 'bo',
      translationTextId: 'wanted',
    );

    expect(order.pinned, same(first));
    expect(order.groups.single.value.single, same(second));
  });

  test('a missing id leaves the text language first', () {
    final order = orderTranslations(
      translations: [_card('en-1', 'en'), _card('bo-1', 'bo')],
      textLanguage: 'bo',
    );

    expect(order.pinned, isNull);
    expect(order.groups.map((g) => g.key), ['bo', 'en']);
  });

  group('versions the reader is drawing', () {
    test('are left out of the list', () {
      final other = _card('zh', 'zh', edition: 'zh-ed');
      final order = orderTranslations(
        translations: [_card('en', 'en', edition: 'en-ed'), other],
        textLanguage: 'en',
        hiddenEditionId: 'en-ed',
      );

      expect(order.groups.single.value.single, same(other));
    });

    test('are not pinned even when the plan names them', () {
      final order = orderTranslations(
        translations: [
          _card('plan-en', 'en', edition: 'en-ed'),
          _card('zh', 'zh', edition: 'zh-ed'),
        ],
        textLanguage: 'bo',
        translationTextId: 'plan-en',
        hiddenEditionId: 'en-ed',
      );

      expect(order.pinned, isNull);
      expect(order.groups.map((g) => g.key), ['zh']);
    });

    test('leave an empty list when nothing else is left', () {
      final order = orderTranslations(
        translations: [_card('en', 'en', edition: 'en-ed')],
        textLanguage: 'en',
        hiddenEditionId: 'en-ed',
      );

      expect(order.isEmpty, isTrue);
    });

    test('cards without an edition id are kept', () {
      final order = orderTranslations(
        translations: [_card('en', 'en')],
        textLanguage: 'en',
        hiddenEditionId: 'en-ed',
      );

      expect(order.groups.single.value, hasLength(1));
    });
  });

  group('a translation line counts as shown', () {
    test('once loaded, and while it loads', () {
      const loaded = SecondaryReaderState(contentBySegmentNumber: {1: 'Om'});
      expect(readerShowsTranslationLine(loaded, 1), isTrue);
      expect(
        readerShowsTranslationLine(
          const SecondaryReaderState(isLoading: true),
          1,
        ),
        isTrue,
      );
    });

    test('not when it is missing, blank or failed', () {
      const loaded = SecondaryReaderState(contentBySegmentNumber: {1: ' '});
      expect(readerShowsTranslationLine(loaded, 1), isFalse);
      expect(readerShowsTranslationLine(loaded, 2), isFalse);
      expect(
        readerShowsTranslationLine(
          const SecondaryReaderState(errorMessage: 'offline'),
          1,
        ),
        isFalse,
      );
    });
  });
}
