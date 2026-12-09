import 'package:flutter_pecha/features/learn/data/models/reel_model.dart';
import 'package:flutter_pecha/features/learn/domain/entities/reel.dart';
import 'package:flutter_test/flutter_test.dart';

Map<String, dynamic> _video({Map<String, dynamic>? overrides}) => {
  'id': 'r1',
  'format': 'REEL',
  'type': 'video',
  'space': {
    'id': 's1',
    'name': 'Tipitaka Chanting Talks',
    'avatar_url': 'https://x/a.webp',
    'is_following': true,
  },
  'caption': 'On patience',
  'language': 'en',
  'published_at': '2026-12-01T10:00:00Z',
  'video': {
    'hls_url': 'https://x/master.m3u8',
    'mp4_url': 'https://x/1080.mp4',
    'duration_ms': 42500,
    'width': 1080,
    'height': 1920,
    'cover_url': 'https://x/cover.webp',
  },
  'full_teaching': {
    'type': 'url',
    'title': 'The full talk',
    'url': 'https://youtube.com/x',
  },
  'counts': {'likes': 1200, 'comments': 12, 'shares': 3},
  'viewer': {'liked': true, 'saved': false},
  ...?overrides,
};

void main() {
  group('ReelModel.fromJson', () {
    test('parses a video reel', () {
      final reel = ReelModel.fromJson(_video())!;
      expect(reel.type, ReelType.video);
      expect(reel.language, 'EN');
      expect(reel.space.isFollowing, isTrue);
      expect(reel.video!.hlsUrl, 'https://x/master.m3u8');
      expect(reel.video!.duration, const Duration(milliseconds: 42500));
      expect(reel.fullTeaching!.type, ReelFullTeachingType.url);
      expect(reel.counts.likes, 1200);
      expect(reel.viewer.liked, isTrue);
      expect(reel.publishedAt, DateTime.utc(2026, 12, 1, 10));
    });

    test('parses a carousel and its image shape', () {
      final reel =
          ReelModel.fromJson({
            'id': 'c1',
            'type': 'carousel',
            'images': [
              {'url': 'https://x/1.webp', 'width': 1080, 'height': 1350},
              {'url': ''},
              {'url': 'https://x/2.webp', 'alt_text': 'Second'},
            ],
          })!;
      expect(reel.type, ReelType.carousel);
      expect(reel.images, hasLength(2));
      expect(reel.images.first.aspectRatio, closeTo(0.8, 1e-9));
      expect(reel.images.last.altText, 'Second');
    });

    test('skips what it cannot show', () {
      expect(ReelModel.fromJson({'id': 'x', 'type': 'story'}), isNull);
      expect(ReelModel.fromJson(_video(overrides: {'video': null})), isNull);
      expect(
        ReelModel.fromJson({'id': 'c', 'type': 'carousel', 'images': []}),
        isNull,
      );
    });

    test('drops a full teaching link it cannot open', () {
      final noUrl =
          ReelModel.fromJson(
            _video(
              overrides: {
                'full_teaching': {'type': 'url', 'title': 'T'},
              },
            ),
          )!;
      expect(noUrl.fullTeaching, isNull);

      final plan =
          ReelModel.fromJson(
            _video(
              overrides: {
                'full_teaching': {
                  'type': 'plan',
                  'title': 'T',
                  'target_id': 'p1',
                },
              },
            ),
          )!;
      expect(plan.fullTeaching!.targetId, 'p1');
    });

    test('guest defaults when viewer and counts are missing', () {
      final json =
          _video()
            ..remove('viewer')
            ..remove('counts');
      final reel = ReelModel.fromJson(json)!;
      expect(reel.viewer.liked, isFalse);
      expect(reel.counts.comments, 0);
    });
  });

  test('a wrongly typed field does not drop the page', () {
    final page = ReelModel.pageFromJson({
      'reels': [
        _video(
          overrides: {
            'caption': 42,
            'counts': {'likes': '1.2K'},
          },
        ),
        {'id': 7, 'type': 'video'},
        _video(overrides: {'id': 'r2'}),
      ],
    });
    expect(page.reels.map((r) => r.id), ['r1', 'r2']);
    expect(page.reels.first.caption, '');
    expect(page.reels.first.counts.likes, 0);
  });

  test('pageFromJson keeps the cursor and skips bad reels', () {
    final page = ReelModel.pageFromJson({
      'reels': [
        _video(),
        {'id': 'bad', 'type': 'nope'},
      ],
      'next_cursor': 'abc',
    });
    expect(page.reels.map((r) => r.id), ['r1']);
    expect(page.nextCursor, 'abc');
    expect(ReelModel.pageFromJson({'reels': []}).nextCursor, isNull);
  });
}
