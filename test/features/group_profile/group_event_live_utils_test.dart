import 'package:flutter_pecha/features/group_profile/domain/entities/group_event.dart';
import 'package:flutter_pecha/features/group_profile/presentation/utils/group_event_live_utils.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('GroupEventLiveUtils.initialLanguage', () {
    test('keeps a supported content language', () {
      expect(GroupEventLiveUtils.initialLanguage('bo'), 'bo');
      expect(GroupEventLiveUtils.initialLanguage('zh'), 'zh');
      expect(GroupEventLiveUtils.initialLanguage(' EN '), 'en');
    });

    test('keeps any content language, English when there is none', () {
      expect(GroupEventLiveUtils.initialLanguage('hi'), 'hi');
      expect(GroupEventLiveUtils.initialLanguage('zh-Hans'), 'zh-hans');
      expect(GroupEventLiveUtils.initialLanguage(''), 'en');
    });
  });

  group('GroupEventLiveUtils.streamLanguages', () {
    GroupEventLink link(String id, String? language, int order) =>
        GroupEventLink(
          id: id,
          type: 'youtube',
          url: 'https://youtu.be/${id.padRight(11, 'x')}',
          language: language,
          displayOrder: order,
        );

    test('lists each link language once, app languages first', () {
      final event = GroupEvent(
        id: 'e1',
        groupId: 'g1',
        youtube: [
          link('a', 'HI', 0),
          link('b', 'zh', 1),
          link('c', 'EN', 2),
          link('d', 'en', 3),
          link('e', null, 4),
        ],
      );
      expect(GroupEventLiveUtils.streamLanguages(event), ['en', 'zh', 'hi']);
    });

    test('skips links the player cannot open', () {
      const event = GroupEvent(
        id: 'e1',
        groupId: 'g1',
        youtube: [
          GroupEventLink(
            id: 'a',
            type: 'youtube',
            url: 'https://www.youtube.com/@channel/live',
            language: 'en',
          ),
          GroupEventLink(
            id: 'b',
            type: 'youtube',
            url: 'https://www.youtube.com/live/dQw4w9WgXcQ?si=abc',
            language: 'bo',
            displayOrder: 1,
          ),
        ],
      );
      expect(GroupEventLiveUtils.streamLanguages(event), ['bo']);
    });

    test('skips links without a url', () {
      const event = GroupEvent(
        id: 'e1',
        groupId: 'g1',
        youtube: [
          GroupEventLink(id: 'a', type: 'youtube', url: ' ', language: 'bo'),
        ],
      );
      expect(GroupEventLiveUtils.streamLanguages(event), isEmpty);
    });
  });

  group('GroupEventLiveUtils.pickLanguage', () {
    test('keeps the current language when the event has it', () {
      expect(GroupEventLiveUtils.pickLanguage(['en', 'bo'], 'bo'), 'bo');
    });

    test('keeps the current language while the list is unknown', () {
      expect(GroupEventLiveUtils.pickLanguage(const [], 'bo'), 'bo');
    });

    test('moves to English, else the first language', () {
      expect(GroupEventLiveUtils.pickLanguage(['zh', 'en'], 'bo'), 'en');
      expect(GroupEventLiveUtils.pickLanguage(['zh', 'hi'], 'bo'), 'zh');
    });

    test('picks a language outside the app\'s own when the event has it', () {
      expect(GroupEventLiveUtils.pickLanguage(['en', 'hi'], 'hi'), 'hi');
    });

    test('another script of the same language comes before English', () {
      expect(GroupEventLiveUtils.pickLanguage(['en', 'zh'], 'zh-hans'), 'zh');
      expect(
        GroupEventLiveUtils.pickLanguage(['en', 'zh-hans'], 'zh'),
        'zh-hans',
      );
    });
  });

  group('GroupEventLiveUtils labels', () {
    test('uses the native name, else the code', () {
      expect(GroupEventLiveUtils.menuLabel('en'), 'English');
      expect(GroupEventLiveUtils.menuLabel('bo'), 'བོད་ཡིག');
      expect(GroupEventLiveUtils.menuLabel('hi'), 'हिन्दी');
      expect(GroupEventLiveUtils.menuLabel('mr'), 'मराठी');
      expect(GroupEventLiveUtils.menuLabel('th'), 'ไทย');
      expect(GroupEventLiveUtils.menuLabel('my'), 'မြန်မာ');
      expect(GroupEventLiveUtils.menuLabel('xx'), 'XX');
    });
  });

  group('GroupEventLiveUtils.isLiveLabel', () {
    test('detects live in the label', () {
      expect(GroupEventLiveUtils.isLiveLabel('live'), isTrue);
      expect(GroupEventLiveUtils.isLiveLabel('Tibetan LIVE'), isTrue);
    });

    test('is false for other labels', () {
      expect(GroupEventLiveUtils.isLiveLabel('recording'), isFalse);
      expect(GroupEventLiveUtils.isLiveLabel(null), isFalse);
    });
  });

  group('GroupEventLiveUtils.videoIdOf', () {
    test('resolves the stream id from the event youtube link', () {
      const event = GroupEvent(
        id: 'e1',
        groupId: 'g1',
        youtube: [
          GroupEventLink(
            id: 'l1',
            type: 'youtube',
            url: 'https://www.youtube.com/watch?v=dQw4w9WgXcQ',
          ),
        ],
      );
      expect(GroupEventLiveUtils.videoIdOf(event), 'dQw4w9WgXcQ');
    });

    test('reads a live link and passes over one it cannot open', () {
      const event = GroupEvent(
        id: 'e1',
        groupId: 'g1',
        youtube: [
          GroupEventLink(
            id: 'l1',
            type: 'youtube',
            url: 'https://www.youtube.com/@channel/live',
          ),
          GroupEventLink(
            id: 'l2',
            type: 'youtube',
            url: 'https://www.youtube.com/live/dQw4w9WgXcQ',
            displayOrder: 1,
          ),
        ],
      );
      expect(GroupEventLiveUtils.videoIdOf(event), 'dQw4w9WgXcQ');
      expect(GroupEventLiveUtils.streamLinkOf(event)?.id, 'l2');
    });

    test('a new session\'s link takes over from the earlier ones', () {
      // ITCC in English on 4 Dec 2026: the morning session's link (1) had
      // ended; the evening talk streamed on the newest link (8).
      const event = GroupEvent(
        id: 'e1',
        groupId: 'g1',
        youtube: [
          GroupEventLink(
            id: 'morning',
            type: 'youtube',
            url: 'https://www.youtube.com/watch?v=xLuCoAIW_s0',
            displayOrder: 1,
          ),
          GroupEventLink(
            id: 'evening',
            type: 'youtube',
            url: 'https://www.youtube.com/watch?v=JkhzEzjdKUw',
            displayOrder: 8,
          ),
          GroupEventLink(
            id: 'talk',
            type: 'youtube',
            url: 'https://www.youtube.com/watch?v=Qn0R21mHpWE',
            displayOrder: 7,
          ),
        ],
      );
      expect(GroupEventLiveUtils.streamLinkOf(event)?.id, 'evening');
      expect(GroupEventLiveUtils.videoIdOf(event), 'JkhzEzjdKUw');
    });

    test('links without an order: the later one in the list', () {
      const event = GroupEvent(
        id: 'e1',
        groupId: 'g1',
        youtube: [
          GroupEventLink(
            id: 'first',
            type: 'youtube',
            url: 'https://www.youtube.com/watch?v=xLuCoAIW_s0',
          ),
          GroupEventLink(
            id: 'second',
            type: 'youtube',
            url: 'https://www.youtube.com/watch?v=JkhzEzjdKUw',
          ),
        ],
      );
      expect(GroupEventLiveUtils.streamLinkOf(event)?.id, 'second');
    });

    test('is null without a usable link', () {
      const none = GroupEvent(id: 'e1', groupId: 'g1');
      const broken = GroupEvent(
        id: 'e1',
        groupId: 'g1',
        youtube: [GroupEventLink(id: 'l1', type: 'youtube', url: 'nope')],
      );
      expect(GroupEventLiveUtils.videoIdOf(none), isNull);
      expect(GroupEventLiveUtils.videoIdOf(broken), isNull);
    });
  });

  group('GroupEventLiveUtils.hasEnded', () {
    final start = DateTime.utc(2026, 10, 5, 9);
    final end = DateTime.utc(2026, 10, 7, 18);

    test('ends at the end date, with the link still attached', () {
      final event = GroupEvent(
        id: 'e1',
        groupId: 'g1',
        startDate: start,
        endDate: end,
      );
      expect(
        GroupEventLiveUtils.hasEnded(
          event,
          end.subtract(const Duration(minutes: 1)),
        ),
        isFalse,
      );
      expect(GroupEventLiveUtils.hasEnded(event, end), isTrue);
    });

    test('with no usable end, ends the grace period after the start', () {
      final noEnd = GroupEvent(id: 'e1', groupId: 'g1', startDate: start);
      final sameEnd = GroupEvent(
        id: 'e1',
        groupId: 'g1',
        startDate: start,
        endDate: start,
      );
      final graceEnd = start.add(GroupEventLiveUtils.liveGrace);
      for (final event in [noEnd, sameEnd]) {
        expect(
          GroupEventLiveUtils.hasEnded(
            event,
            graceEnd.subtract(const Duration(minutes: 1)),
          ),
          isFalse,
        );
        expect(GroupEventLiveUtils.hasEnded(event, graceEnd), isTrue);
      }
    });

    test('a recurring event or one with no start never ends', () {
      final recurring = GroupEvent(
        id: 'e1',
        groupId: 'g1',
        startDate: start,
        endDate: end,
        isRecurring: true,
      );
      const undated = GroupEvent(id: 'e1', groupId: 'g1');
      final later = end.add(const Duration(days: 30));
      expect(GroupEventLiveUtils.hasEnded(recurring, later), isFalse);
      expect(GroupEventLiveUtils.hasEnded(undated, later), isFalse);
    });
  });

  group('GroupEventLiveUtils.liveLanguages', () {
    GroupEventLink link(String id, String language, int order, String label) =>
        GroupEventLink(
          id: id,
          type: 'youtube',
          url: 'https://youtu.be/${id.padRight(11, 'x')}',
          label: label,
          language: language,
          displayOrder: order,
        );
    final now = DateTime.utc(2026, 12, 6, 10);

    test('a language counts when its newest link says live', () {
      final event = GroupEvent(
        id: 'e1',
        groupId: 'g1',
        youtube: [
          link('a', 'en', 0, 'Day 1 recording'),
          link('b', 'en', 1, 'Day 2 Live'),
          link('c', 'BO', 2, 'Live'),
          link('d', 'bo', 3, 'Day 2 recording'),
          link('e', 'zh', 4, 'Delivered'),
        ],
      );
      expect(GroupEventLiveUtils.liveLanguages(event, now), {'en'});
    });

    test('none once the event is over', () {
      final event = GroupEvent(
        id: 'e1',
        groupId: 'g1',
        startDate: now.subtract(const Duration(days: 2)),
        endDate: now.subtract(const Duration(days: 1)),
        youtube: [link('a', 'en', 0, 'Live')],
      );
      expect(GroupEventLiveUtils.liveLanguages(event, now), isEmpty);
    });

    test('the menu dots no language whose newest link is a recording', () {
      final event = GroupEvent(
        id: 'e1',
        groupId: 'g1',
        youtube: [
          link('a', 'en', 0, 'Live'),
          link('b', 'bo', 1, 'Day 2 recording'),
        ],
      );
      // Both played on this visit; only English is live.
      expect(
        GroupEventLiveUtils.menuLiveLanguages(event, now, ['en', 'bo']),
        {'en'},
      );
    });

    test('the menu keeps a stream seen live past the event end', () {
      final event = GroupEvent(
        id: 'e1',
        groupId: 'g1',
        startDate: now.subtract(const Duration(days: 2)),
        endDate: now.subtract(const Duration(minutes: 5)),
        youtube: [link('a', 'en', 0, 'Live')],
      );
      expect(
        GroupEventLiveUtils.menuLiveLanguages(event, now, ['en']),
        {'en'},
      );
      expect(GroupEventLiveUtils.menuLiveLanguages(null, now, ['bo']), {'bo'});
    });
  });
}
