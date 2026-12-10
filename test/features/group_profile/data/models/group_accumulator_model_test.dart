import 'package:flutter_pecha/features/group_profile/data/models/group_accumulator_model.dart';
import 'package:flutter_pecha/features/group_profile/domain/entities/group_accumulator.dart';
import 'package:flutter_test/flutter_test.dart';

Map<String, dynamic> _json({Object? mantra, Object? malaImage}) => {
  'id': 'acc-1',
  'preset_accumulator_id': null,
  'text_id': null,
  'mantra_id': 'mantra-1',
  'group_id': 'group-1',
  'title': 'Space accumulation',
  if (mantra != null) 'mantra': mantra,
  if (malaImage != null) 'mala_image': malaImage,
};

const _mantraJson = {
  'id': 'mantra-1',
  'mantra': 'ཨོཾ་ཨཀྵོ་བྷྱ་ཧཱུྃ།',
  'title': 'Buddha Akshobhya Mantra',
  'pronunciation': 'Om Akshobhya Hum',
  'audio_url': null,
  'mala_image_id': 'img-1',
  'mala_image_url': 'https://example.com/default.webp',
  'deity_image': {
    'thumbnail': 'https://example.com/t.webp',
    'medium': 'https://example.com/m.webp',
    'original': 'https://example.com/o.webp',
  },
};

/// An accumulator as `GET /v2/spaces/practices?types=accumulator` sends it
/// (dev API, 2026-12-08), after `v1KeysFromV2` renamed `space_id`. The
/// signed image URLs are shortened.
const _feedAccumulatorJson = <String, dynamic>{
  'id': 'f56aeaee-befb-4716-b211-5dc05503d9e9',
  'preset_accumulator_id': '906c2855-a58d-4857-9f9d-2b7acd3bed44',
  'text_id': null,
  'mantra_id': 'fe99a463-0ff4-4588-9791-d938aaebc73c',
  'mantra': null,
  'mala_image': null,
  'own_mantra_id': null,
  'own_mala_image_id': null,
  'group_id': 'b9ef4385-28e1-413e-9666-6783e86560e9',
  'title':
      "10,000,000 Mani Mantras for His Holiness The Dalai Lama's 91st Birthday",
  'image': {
    'thumbnail': 'https://example.com/thumbnail/hq720.webp',
    'medium': 'https://example.com/medium/hq720.webp',
    'original': 'https://example.com/original/hq720.webp',
  },
  'image_key': 'images/plan_images/original/hq720.webp',
  'target_count': 10000000,
  'start_date': '2026-07-01T00:00:00Z',
  'end_date': '2026-09-30T00:00:00Z',
  'description': null,
  'metadata': null,
  'links': <dynamic>[],
  'is_joined': false,
  'member_count': 61,
  'total_count': null,
  'created_at': '2026-07-01T06:35:54.676614Z',
  'updated_at': '2026-07-06T01:19:25.015862Z',
};

void main() {
  group('GroupAccumulatorModel total_count', () {
    test('the feed sends null, which stays null rather than 0', () {
      final item =
          GroupAccumulatorModel.fromJson(_feedAccumulatorJson).toEntity();

      expect(item.totalCount, isNull);
      expect(item.targetCount, 10000000);
      expect(item.memberCount, 61);
      expect(item.groupId, 'b9ef4385-28e1-413e-9666-6783e86560e9');
      // The bar still has a value to draw.
      expect(item.progressFraction, 0);
    });

    test('the detail sends the number, which is kept', () {
      final detail =
          GroupAccumulatorModel.fromJson({
            ..._feedAccumulatorJson,
            'total_count': 314988,
            'total_today_count': 0,
          }).toDetailEntity();

      expect(detail.totalCount, 314988);
      expect(detail.progressFraction, closeTo(0.0314988, 1e-9));
    });

    test('a real zero stays zero', () {
      final detail =
          GroupAccumulatorModel.fromJson({
            ..._feedAccumulatorJson,
            'total_count': 0,
          }).toDetailEntity();

      expect(detail.totalCount, 0);
    });

    test('a missing key gives null', () {
      final item = GroupAccumulatorModel.fromJson(_json()).toEntity();

      expect(item.totalCount, isNull);
    });

    test('a total past the target caps the bar at full', () {
      final detail =
          GroupAccumulatorModel.fromJson({
            ..._json(),
            'target_count': 108,
            'total_count': 3188,
          }).toDetailEntity();

      expect(detail.totalCount, 3188);
      expect(detail.progressFraction, 1);
      expect(detail.progressPercent, 100);
    });
  });

  group('GroupAccumulator.progressPercent', () {
    GroupAccumulator of(int total, int target) => GroupAccumulator(
      id: 'acc-1',
      presetAccumulatorId: '',
      groupId: 'group-1',
      title: 'Accumulate merit',
      targetCount: target,
      totalCount: total,
    );

    test('rounds down, matching the Practice card', () {
      // 8.93%: the page said 9% while the card said 8%.
      expect(of(109, 1220).progressPercent, 8);
    });

    test('exact ratios keep their percent', () {
      // As doubles, 0.29 * 100 is 28.999999999999996.
      expect(of(29, 100).progressPercent, 29);
      expect(of(57, 100).progressPercent, 57);
      expect(of(290, 1000).progressPercent, 29);
    });

    test('shows 100 only at the target', () {
      expect(of(1219, 1220).progressPercent, 99);
      expect(of(1220, 1220).progressPercent, 100);
      expect(of(5000, 1220).progressPercent, 100);
    });

    test('is 0 without a target or a total', () {
      expect(of(109, 0).progressPercent, 0);
      expect(
        const GroupAccumulator(
          id: 'acc-1',
          presetAccumulatorId: '',
          groupId: 'group-1',
          title: 'Accumulate merit',
          targetCount: 1220,
        ).progressPercent,
        0,
      );
    });
  });

  group('GroupAccumulatorModel.fromJson', () {
    test('parses the space mantra and the resolved mala skin', () {
      final detail =
          GroupAccumulatorModel.fromJson(
            _json(
              mantra: _mantraJson,
              malaImage: {'id': 'img-2', 'url': 'https://example.com/skin.webp'},
            ),
          ).toDetailEntity();

      expect(detail.presetAccumulatorId, isEmpty);
      expect(detail.mantra?.id, 'mantra-1');
      expect(detail.mantra?.text, 'ཨོཾ་ཨཀྵོ་བྷྱ་ཧཱུྃ།');
      expect(detail.mantra?.title, 'Buddha Akshobhya Mantra');
      expect(detail.mantra?.pronunciation, 'Om Akshobhya Hum');
      expect(detail.mantra?.beadImageUrl, 'https://example.com/default.webp');
      expect(detail.mantra?.deityImage, isNotNull);
      expect(detail.malaImageUrl, 'https://example.com/skin.webp');
      expect(detail.hasMantraContent, isTrue);
    });

    test('list entity carries the mantra too', () {
      final item = GroupAccumulatorModel.fromJson(
        _json(mantra: _mantraJson),
      ).toEntity();

      expect(item.mantra?.pronunciation, 'Om Akshobhya Hum');
    });

    test('a missing or null mantra gives null', () {
      final missing = GroupAccumulatorModel.fromJson(_json()).toDetailEntity();
      final nulled =
          GroupAccumulatorModel.fromJson({
            ..._json(),
            'mantra': null,
            'mala_image': null,
          }).toDetailEntity();

      expect(missing.mantra, isNull);
      expect(missing.malaImageUrl, isNull);
      expect(nulled.mantra, isNull);
      expect(nulled.malaImageUrl, isNull);
    });

    test('an empty mala skin url gives null', () {
      final detail =
          GroupAccumulatorModel.fromJson(
            _json(malaImage: {'id': 'img-2', 'url': ''}),
          ).toDetailEntity();

      expect(detail.malaImageUrl, isNull);
    });
  });

  group('GroupAccumulatorMember.displayName', () {
    test('prefers the display name over the full name', () {
      const member = GroupAccumulatorMember(
        userId: 'u1',
        username: 'tenzin',
        fullname: 'Tenzin Dorje',
        userDisplayName: '  tenz  ',
      );

      expect(member.displayName, 'tenz');
    });

    test('falls back to the full name, then the username', () {
      const withFullname = GroupAccumulatorMember(
        userId: 'u1',
        username: 'tenzin',
        fullname: 'Tenzin Dorje',
        userDisplayName: '  ',
      );
      const withUsername = GroupAccumulatorMember(
        userId: 'u2',
        username: 'tenzin',
        fullname: '',
      );

      expect(withFullname.displayName, 'Tenzin Dorje');
      expect(withUsername.displayName, 'tenzin');
    });
  });

  group('GroupAccumulatorUserContribution.displayName', () {
    test('prefers the display name over the full name', () {
      const contribution = GroupAccumulatorUserContribution(
        username: 'tenzin',
        fullname: 'Tenzin Dorje',
        userDisplayName: 'tenz',
      );

      expect(contribution.displayName, 'tenz');
    });

    test('falls back to the full name, then the username', () {
      const withFullname = GroupAccumulatorUserContribution(
        username: 'tenzin',
        fullname: 'Tenzin Dorje',
      );
      const withUsername = GroupAccumulatorUserContribution(
        username: 'tenzin',
      );

      expect(withFullname.displayName, 'Tenzin Dorje');
      expect(withUsername.displayName, 'tenzin');
    });
  });

  group('display_name from the API', () {
    test('member fromJson forwards display_name', () {
      final member =
          GroupAccumulatorMemberModel.fromJson({
            'user_id': 'u1',
            'username': 'tenzin',
            'fullname': 'Tenzin Dorje',
            'display_name': 'Tenz',
          }).toEntity();

      expect(member.userDisplayName, 'Tenz');
      expect(member.displayName, 'Tenz');
    });

    test('member without display_name falls back to fullname', () {
      final member =
          GroupAccumulatorMemberModel.fromJson({
            'user_id': 'u1',
            'username': 'tenzin',
            'fullname': 'Tenzin Dorje',
          }).toEntity();

      expect(member.userDisplayName, isNull);
      expect(member.displayName, 'Tenzin Dorje');
    });

    test('contribution fromJson forwards display_name', () {
      final contribution =
          GroupAccumulatorUserContributionModel.fromJson({
            'username': 'tenzin',
            'fullname': 'Tenzin Dorje',
            'display_name': 'Tenz',
          }).toEntity();

      expect(contribution.userDisplayName, 'Tenz');
      expect(contribution.displayName, 'Tenz');
    });
  });
}
