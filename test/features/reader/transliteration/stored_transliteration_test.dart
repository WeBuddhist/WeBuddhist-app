import 'package:flutter_pecha/features/reader/domain/transliteration/stored_transliteration.dart';
import 'package:flutter_test/flutter_test.dart';

StoredTransliteration _stored(
  String id,
  String audience, {
  String script = 'Latn',
  String? source = 'https://kagyumonlam.org',
  bool stale = false,
}) => StoredTransliteration(
  editionId: id,
  script: script,
  audience: audience,
  source: source,
  stale: stale,
);

void main() {
  group('normalizeAudience', () {
    test('a language name and its code are the same audience', () {
      // The dev library says `english`; the issue's examples say `en`.
      expect(normalizeAudience('english'), 'en');
      expect(normalizeAudience(' French '), 'fr');
      expect(normalizeAudience('EN'), 'en');
      expect(normalizeAudience('es'), 'es');
    });

    test('a tag keeps its main part', () {
      expect(normalizeAudience('zh-Hant'), 'zh');
      expect(normalizeAudience('pt_BR'), 'pt');
    });

    test('a value that names no known language is kept, in lower case', () {
      expect(normalizeAudience('Klingon'), 'klingon');
      expect(normalizeAudience('old-norse'), 'old-norse');
    });

    test('nothing given is no audience', () {
      expect(normalizeAudience(null), '');
      expect(normalizeAudience('  '), '');
    });
  });

  group('StoredTransliteration', () {
    test('reads the library\'s values', () {
      final stored = StoredTransliteration.fromLibrary(
        editionId: 'ED7',
        script: 'Latn',
        phoneticsFor: 'english',
        source: ' https://kagyumonlam.org ',
        stale: true,
      );
      expect(stored.audience, 'en');
      expect(stored.source, 'https://kagyumonlam.org');
      expect(stored.stale, isTrue);
      expect(stored.isLatin, isTrue);
    });

    test('its font follows its script, not the text\'s language', () {
      expect(_stored('a', 'en').fontLanguage, 'en');
      expect(_stored('a', 'fr').fontLanguage, 'en');
      expect(_stored('a', 'zh', script: 'Hant').fontLanguage, 'zh');
      expect(_stored('a', 'ru', script: 'Cyrl').fontLanguage, 'mn');
    });

    test('survives a round trip through json', () {
      final stored = _stored('ED7', 'en', stale: true);
      expect(StoredTransliteration.fromJson(stored.toJson()), stored);
    });
  });

  group('StoredTransliterationPick', () {
    test('names the audience, script and source, not the edition', () {
      final pick = _stored('ED7', 'en').pickId;
      expect(pick, 'library:en:Latn:https://kagyumonlam.org');
      // The same publisher's English on another text is the same pick.
      expect(_stored('OTHER', 'en').pickId, pick);
    });

    test('parses back, colons of the source included', () {
      final pick =
          StoredTransliterationPick.parse(
            'library:en:Latn:https://kagyumonlam.org',
          )!;
      expect(pick.audience, 'en');
      expect(pick.script, 'Latn');
      expect(pick.source, 'https://kagyumonlam.org');
      expect(
        StoredTransliterationPick.parse('library:zh:Hant:')!.source,
        isNull,
      );
    });

    test('a converter script is not a stored pick', () {
      expect(StoredTransliterationPick.isStored('phonetic'), isFalse);
      expect(StoredTransliterationPick.isStored('phonetic:hi'), isFalse);
      expect(StoredTransliterationPick.isStored(null), isFalse);
      expect(StoredTransliterationPick.parse('phonetic'), isNull);
    });
  });

  group('resolveStoredTransliteration', () {
    final english = _stored('en-ed', 'en');
    final french = _stored('fr-ed', 'fr');
    final spanish = _stored('es-ed', 'es');
    final options = [english, french, spanish];

    StoredTransliteration? resolve(
      String? pick, {
      String ui = 'en',
      List<StoredTransliteration>? of,
      bool asWritten = false,
    }) => resolveStoredTransliteration(
      options: of ?? options,
      pick: pick,
      uiLanguage: ui,
      pickIsAsWritten: asWritten,
    );

    test('a text with none is never shown through one', () {
      expect(resolve(english.pickId, of: const []), isNull);
      expect(resolve('phonetic', of: const []), isNull);
    });

    test('no pick is the text as written', () {
      expect(resolve(null), isNull);
    });

    test('a pick naming the script the text is written in is as written', () {
      expect(resolve('tibetan', asWritten: true), isNull);
    });

    test('a stored pick shows that transliteration', () {
      expect(resolve(french.pickId), french);
      expect(resolve(spanish.pickId, ui: 'en'), spanish);
    });

    test('a stored pick from another publisher keeps its audience', () {
      final other = _stored('x', 'fr', source: 'https://example.org').pickId;
      expect(resolve(other), french);
    });

    test('a converter script becomes the one for the app language', () {
      // The reader asked for Roman on the phone; this text has people's.
      expect(resolve('phonetic', ui: 'en'), english);
      expect(resolve('phonetic', ui: 'fr'), french);
    });

    test('with none for the app language, the English one', () {
      expect(resolve('phonetic:hi', ui: 'hi'), english);
      expect(resolve(_stored('x', 'de').pickId, ui: 'mn'), english);
    });

    test('with neither, the text as written', () {
      final chinese = _stored('zh-ed', 'zh', script: 'Hant');
      expect(resolve('phonetic', ui: 'en', of: [chinese]), isNull);
      expect(resolve('phonetic', ui: 'zh', of: [chinese]), chinese);
    });
  });

  group('names', () {
    test('a source is named only between two of a kind', () {
      final ours = _stored('a', 'en');
      final theirs = _stored('b', 'en', source: 'https://www.example.org/x');
      final french = _stored('c', 'fr');
      expect(storedTransliterationNeedsSource(ours, [ours, french]), isFalse);
      expect(storedTransliterationNeedsSource(ours, [ours, theirs]), isTrue);
    });

    test('a script is named only between two for the same readers', () {
      final characters = _stored('a', 'zh', script: 'Hant');
      final pinyin = _stored('b', 'zh', script: 'Latn');
      final english = _stored('c', 'en', script: 'Latn');
      expect(
        storedTransliterationNeedsScript(characters, [characters, english]),
        isFalse,
      );
      expect(
        storedTransliterationNeedsScript(characters, [characters, pinyin]),
        isTrue,
      );
      expect(
        storedTransliterationNeedsSource(characters, [characters, pinyin]),
        isFalse,
      );
    });

    test('a link is named by its host', () {
      expect(
        storedTransliterationSourceLabel('https://www.kagyumonlam.org/books'),
        'kagyumonlam.org',
      );
      expect(storedTransliterationSourceLabel('Rigpa'), 'Rigpa');
    });
  });
}
