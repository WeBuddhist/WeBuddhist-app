import 'package:flutter_pecha/features/mala/data/models/mala_request_model.dart';
import 'package:flutter_pecha/features/mala/domain/entities/mala_request.dart';
import 'package:flutter_pecha/features/mala/domain/entities/space_mala_draft.dart';
import 'package:flutter_pecha/shared/domain/value_objects/responsive_image.dart';
import 'package:flutter_test/flutter_test.dart';

/// A request as `GET /v2/spaces/{id}/mala-requests/{id}` sends it.
Map<String, dynamic> _json() => {
  'id': 'r1',
  'space_id': 'g1',
  'status': 'CHANGES_REQUESTED',
  'name': 'Medicine Buddha',
  'mantras': [
    {
      'original_script': 'ཏདྱ་ཐཱ།',
      'pronunciations': [
        {'language': 'EN', 'text': 'Tadyatha'},
      ],
    },
  ],
  'beads_per_round': 54,
  'mala_image_id': 's1',
  'mala_skin': {'id': 's1', 'name': 'jade', 'url': 'https://s3/s1.webp'},
  'background_image_key': 'images/k.webp',
  'background_image': {
    'thumbnail': 'https://s3/t.webp',
    'medium': 'https://s3/m.webp',
    'original': 'https://s3/o.webp',
  },
  'notes': 'Monthly puja',
  'audience': 'SPACE',
  'reply': 'Please add the Sanskrit script too.',
  'mantra_id': null,
  'requester': {'id': 'u1', 'first_name': 'Ana', 'last_name': null},
  'submitted_at': '2026-12-07T10:00:00Z',
  'reviewed_at': '2026-12-08T09:00:00Z',
  'created_at': '2026-12-07T10:00:00Z',
  'updated_at': '2026-12-08T09:00:00Z',
};

void main() {
  group('MalaRequestModel', () {
    test('reads every field it keeps', () {
      final model = MalaRequestModel.fromJson(_json());
      expect(model.id, 'r1');
      expect(model.spaceId, 'g1');
      expect(model.status, 'CHANGES_REQUESTED');
      expect(model.mantras.single.originalScript, 'ཏདྱ་ཐཱ།');
      expect(
        model.mantras.single.pronunciations.single,
        const MalaRequestPronunciationModel(language: 'EN', text: 'Tadyatha'),
      );
      expect(model.beadsPerRound, 54);
      expect(model.malaImageId, 's1');
      expect(model.malaSkinUrl, 'https://s3/s1.webp');
      expect(model.backgroundImage?.medium, 'https://s3/m.webp');
      expect(model.reply, 'Please add the Sanskrit script too.');
      expect(model.mantraId, isNull);
    });

    test('round-trips through toJson', () {
      final model = MalaRequestModel.fromJson(_json());
      expect(MalaRequestModel.fromJson(model.toJson()), model);
    });

    test('a sparse payload falls back to safe defaults', () {
      final model = MalaRequestModel.fromJson(const {'id': 'r1'});
      expect(model.name, '');
      expect(model.mantras, isEmpty);
      expect(model.beadsPerRound, SpaceMalaDraft.defaultBeadsPerRound);
      expect(model.backgroundImage, isNull);
      expect(model.toEntity().status, MalaRequestStatus.unknown);
    });

    test('toEntity maps the status and parses the send time', () {
      final request = MalaRequestModel.fromJson(_json()).toEntity();
      expect(request.status, MalaRequestStatus.changesRequested);
      expect(request.malaSkinUrl, 'https://s3/s1.webp');
      expect(request.submittedAt, DateTime.utc(2026, 12, 7, 10));
      expect(request.mantraId, isNull);
    });

    test('toEntity turns blank text into null', () {
      final request =
          const MalaRequestModel(
            id: 'r1',
            spaceId: 'g1',
            status: 'IN_REVIEW',
            name: 'Tara',
            notes: ' ',
            reply: '',
            backgroundImage: ResponsiveImage(),
          ).toEntity();
      expect(request.notes, isNull);
      expect(request.reply, isNull);
      expect(request.submittedAt, isNull);
    });
  });

  group('MalaRequestStatus.fromApi', () {
    test('knows the four statuses and nothing else', () {
      expect(
        MalaRequestStatus.fromApi('IN_REVIEW'),
        MalaRequestStatus.inReview,
      );
      expect(
        MalaRequestStatus.fromApi('CHANGES_REQUESTED'),
        MalaRequestStatus.changesRequested,
      );
      expect(MalaRequestStatus.fromApi('APPROVED'), MalaRequestStatus.approved);
      expect(MalaRequestStatus.fromApi('REJECTED'), MalaRequestStatus.rejected);
      expect(MalaRequestStatus.fromApi('ARCHIVED'), MalaRequestStatus.unknown);
      expect(MalaRequestStatus.fromApi(null), MalaRequestStatus.unknown);
    });
  });

  group('buildMalaRequestBody', () {
    test('sends one mantra with the typed pronunciations', () {
      final body = buildMalaRequestBody(
        draft: const SpaceMalaDraft(
          name: ' Tara ',
          script: ' ༀ་ཏཱ་རེ། ',
          pronunciations: {'en': ' Om Tare ', 'zh': '', 'zh_Hans': 'a'},
          malaSkinId: 's1',
          beadsPerRound: 27,
          notes: ' From our lineage ',
        ),
        backgroundImageKey: 'images/k.webp',
      );
      expect(body, {
        'name': 'Tara',
        'mantras': [
          {
            'original_script': 'ༀ་ཏཱ་རེ།',
            'pronunciations': [
              {'language': 'EN', 'text': 'Om Tare'},
              {'language': 'ZH-HANS', 'text': 'a'},
            ],
          },
        ],
        'beads_per_round': 27,
        'mala_image_id': 's1',
        'background_image_key': 'images/k.webp',
        'notes': 'From our lineage',
        'audience': 'SPACE',
      });
    });

    test('leaves out the skin, image and blank notes when not set', () {
      final body = buildMalaRequestBody(
        draft: const SpaceMalaDraft(name: 'Tara', script: 'x', notes: '  '),
      );
      expect(body.keys, [
        'name',
        'mantras',
        'beads_per_round',
        'audience',
      ]);
      expect(body['beads_per_round'], 108);
      expect((body['mantras'] as List).single['pronunciations'], isEmpty);
    });

    test('keeps the first of two spellings of one language', () {
      final body = buildMalaRequestBody(
        draft: const SpaceMalaDraft(
          name: 'Tara',
          script: 'x',
          pronunciations: {'zh-hans': 'a', 'zh_Hans': 'b'},
        ),
      );
      final pronunciations =
          (body['mantras'] as List).single['pronunciations'] as List;
      expect(pronunciations, [
        {'language': 'ZH-HANS', 'text': 'a'},
      ]);
    });
  });
}
