import 'package:flutter_pecha/features/reader/data/models/reader_slot_config.dart';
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
        hiddenEditionIds: {'en-ed'},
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
        hiddenEditionIds: {'en-ed'},
      );

      expect(order.pinned, isNull);
      expect(order.groups.map((g) => g.key), ['zh']);
    });

    test('leave an empty list when nothing else is left', () {
      final order = orderTranslations(
        translations: [_card('en', 'en', edition: 'en-ed')],
        textLanguage: 'en',
        hiddenEditionIds: {'en-ed'},
      );

      expect(order.isEmpty, isTrue);
    });

    test('a hidden text id hides its card too', () {
      final other = _card('zh', 'zh', edition: 'zh-ed');
      final order = orderTranslations(
        translations: [_card('bo-text', 'bo', edition: 'bo-ed'), other],
        textLanguage: 'bo',
        hiddenEditionIds: {'bo-text'},
      );

      expect(order.groups.single.value.single, same(other));
    });

    test('cards without an edition id are kept', () {
      final order = orderTranslations(
        translations: [_card('en', 'en')],
        textLanguage: 'en',
        hiddenEditionIds: {'en-ed'},
      );

      expect(order.groups.single.value, hasLength(1));
    });
  });

  group('readerShownEditionIds', () {
    const primary = ReaderSlotConfig(
      languageCode: 'bo',
      languageLabel: 'Tibetan',
      versionId: 'bo-ed',
    );
    const secondary = ReaderSlotConfig(
      languageCode: 'en',
      languageLabel: 'English',
      versionId: 'en-ed',
    );

    test('a translation shown alone hides only the translation', () {
      final ids = readerShownEditionIds(
        const ReaderDualLayoutSettings(
          secondaryEnabled: true,
          originalVisible: false,
          primary: primary,
          secondary: secondary,
        ),
        loadedTextId: 'bo-ed',
        translationLineShown: true,
      );

      expect(ids, {'en-ed'});
    });

    test('original and translation together hide both', () {
      final ids = readerShownEditionIds(
        const ReaderDualLayoutSettings(
          secondaryEnabled: true,
          primary: primary,
          secondary: secondary,
        ),
        loadedTextId: 'bo-ed',
        translationLineShown: true,
      );

      expect(ids, {'bo-ed', 'en-ed'});
    });

    test('no translation layer hides the loaded text', () {
      final ids = readerShownEditionIds(
        const ReaderDualLayoutSettings(
          secondaryEnabled: false,
          primary: ReaderSlotConfig(
            languageCode: 'en',
            languageLabel: 'English',
          ),
          secondary: secondary,
        ),
        loadedTextId: 'loaded-ed',
        translationLineShown: false,
      );

      expect(ids, {'loaded-ed'});
    });
    test('a translation whose line is not on screen stays listed', () {
      // The layer failed or has no line for the verse: the original is
      // drawn in its place, even with "translation only" on.
      final ids = readerShownEditionIds(
        const ReaderDualLayoutSettings(
          secondaryEnabled: true,
          originalVisible: false,
          primary: primary,
          secondary: secondary,
        ),
        loadedTextId: 'bo-ed',
        translationLineShown: false,
      );

      expect(ids, {'bo-ed'});
    });
  });
}
