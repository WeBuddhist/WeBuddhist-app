import 'package:flutter_pecha/features/mala/data/models/space_mantra_model.dart';
import 'package:flutter_pecha/features/mala/domain/entities/space_mala_draft.dart';
import 'package:flutter_test/flutter_test.dart';

Map<String, dynamic> _json() => {
  'id': 'm1',
  'metadata': [
    {
      'language': 'EN',
      'title': 'Medicine Buddha',
      'mantra': 'ཏདྱ་ཐཱ།',
      'pronunciation': 'Tadyatha',
    },
    {
      'language': 'BO',
      'title': 'སྨན་བླ།',
      'mantra': 'ཏདྱ་ཐཱ།',
      'pronunciation': null,
    },
  ],
  'mala_image_id': 's1',
  'mala_image_url': 'https://s3/bead.webp',
  'deity_image': {
    'thumbnail': 'https://s3/t.webp',
    'medium': 'https://s3/m.webp',
    'original': 'https://s3/o.webp',
  },
  'owner_group_id': 'g1',
};

void main() {
  group('SpaceMantraModel', () {
    test('round-trips through json', () {
      final model = SpaceMantraModel.fromJson(_json());
      expect(SpaceMantraModel.fromJson(model.toJson()), model);
    });

    test('tolerates missing and wrong-typed fields', () {
      final model = SpaceMantraModel.fromJson({
        'id': 'm1',
        'metadata': ['junk', <String, dynamic>{}],
        'deity_image': 'nope',
      });
      expect(model.metadata.single.language, '');
      expect(model.deityImage, isNull);
      expect(model.malaImageUrl, isNull);
    });

    test('toEntity picks the content language', () {
      final mala = SpaceMantraModel.fromJson(_json()).toEntity('bo')!;
      expect(mala.title, 'སྨན་བླ།');
      expect(mala.pronunciation, isNull);
      expect(mala.beadImageUrl, 'https://s3/bead.webp');
      expect(mala.deityImage?.medium, 'https://s3/m.webp');
    });

    test('toEntity falls back to English, then the first language', () {
      final model = SpaceMantraModel.fromJson(_json());
      expect(model.toEntity('hi')!.title, 'Medicine Buddha');

      final noEnglish = SpaceMantraModel.fromJson({
        ..._json(),
        'metadata': [(_json()['metadata'] as List)[1]],
      });
      expect(noEnglish.toEntity('hi')!.title, 'སྨན་བླ།');
    });

    test('toEntity is null without an id or a language', () {
      expect(SpaceMantraModel.fromJson({..._json(), 'id': ''}).toEntity('en'),
          isNull);
      expect(
        SpaceMantraModel.fromJson({..._json(), 'metadata': []}).toEntity('en'),
        isNull,
      );
    });
  });

  group('mantraLanguageCode', () {
    test('upper-cases and hyphenates app codes', () {
      expect(mantraLanguageCode('en'), 'EN');
      expect(mantraLanguageCode('zh-hans'), 'ZH-HANS');
      expect(mantraLanguageCode('zh_Hans'), 'ZH-HANS');
    });
  });

  group('buildCreateSpaceMantraBody', () {
    test('repeats name and script in one entry per pronunciation', () {
      final body = buildCreateSpaceMantraBody(
        spaceId: 'g1',
        draft: const SpaceMalaDraft(
          name: '  Medicine Buddha ',
          script: ' ཏདྱ་ཐཱ། ',
          pronunciations: {'en': ' Tadyatha ', 'zh': '', 'bo': 'ཏདྱ'},
          malaSkinId: 's1',
        ),
        fallbackLanguage: 'en',
      );
      expect(body, {
        'owner_type': 'space',
        'owner_id': 'g1',
        'metadata': [
          {
            'language': 'EN',
            'title': 'Medicine Buddha',
            'mantra': 'ཏདྱ་ཐཱ།',
            'pronunciation': 'Tadyatha',
          },
          {
            'language': 'BO',
            'title': 'Medicine Buddha',
            'mantra': 'ཏདྱ་ཐཱ།',
            'pronunciation': 'ཏདྱ',
          },
        ],
        'mala_image_id': 's1',
      });
    });

    test('sends one fallback entry when no pronunciation was typed', () {
      final body = buildCreateSpaceMantraBody(
        spaceId: 'g1',
        draft: const SpaceMalaDraft(
          name: 'Tara',
          script: 'ༀ་ཏཱ་རེ།',
          pronunciations: {'en': '  '},
        ),
        fallbackLanguage: 'bo',
      );
      expect(body['metadata'], [
        {'language': 'BO', 'title': 'Tara', 'mantra': 'ༀ་ཏཱ་རེ།'},
      ]);
      expect(body.containsKey('mala_image_id'), isFalse);
    });

    test('keeps the first of two codes for the same language', () {
      final body = buildCreateSpaceMantraBody(
        spaceId: 'g1',
        draft: const SpaceMalaDraft(
          name: 'Tara',
          script: 'x',
          pronunciations: {'zh-hans': 'a', 'zh_Hans': 'b'},
        ),
        fallbackLanguage: 'en',
      );
      final metadata = body['metadata'] as List;
      expect(metadata, hasLength(1));
      expect((metadata.single as Map)['pronunciation'], 'a');
    });
  });

  group('SpaceMalaDraft.canSubmit', () {
    test('needs a name and the script or a pronunciation', () {
      expect(const SpaceMalaDraft(name: 'a', script: 'b').canSubmit, isTrue);
      expect(const SpaceMalaDraft(name: ' ', script: 'b').canSubmit, isFalse);
      expect(const SpaceMalaDraft(name: 'a', script: '').canSubmit, isFalse);
      expect(
        const SpaceMalaDraft(
          name: 'a',
          script: '',
          pronunciations: {'en': 'om', 'bo': ''},
        ).canSubmit,
        isTrue,
      );
      expect(
        const SpaceMalaDraft(
          name: 'a',
          script: ' ',
          pronunciations: {'en': ' '},
        ).canSubmit,
        isFalse,
      );
    });

    test('starts at 108 beads with no notes', () {
      const draft = SpaceMalaDraft(name: 'a', script: 'b');
      expect(draft.beadsPerRound, 108);
      expect(draft.notes, '');
      expect(SpaceMalaDraft.beadsPerRoundOptions, [108, 54, 27, 21]);
    });
  });
}
