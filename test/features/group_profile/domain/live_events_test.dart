import 'package:flutter_pecha/features/group_profile/domain/entities/group_event.dart';
import 'package:flutter_pecha/features/group_profile/domain/live_events.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:timezone/data/latest.dart' as tz;

void main() {
  setUpAll(tz.initializeTimeZones);

  // 10:00 UTC
  final now = DateTime.utc(2026, 12, 4, 10);

  GroupEvent event(
    String id, {
    bool featured = false,
    int participants = 0,
    String? startTime,
    String? endTime,
  }) => GroupEvent(
    id: id,
    groupId: 'g-$id',
    featured: featured,
    participantCount: participants,
    timezone: 'UTC',
    startTime: startTime,
    endTime: endTime,
  );

  test('drops events outside their daily window', () {
    final live = liveEventsAt([
      event('on', startTime: '09:00', endTime: '11:00'),
      event('later', startTime: '18:00', endTime: '20:00'),
      event('all-day'),
    ], now);

    expect(live.map((e) => e.id), ['on', 'all-day']);
  });

  test('featured first, then most participants, then backend order', () {
    final live = liveEventsAt([
      event('a', participants: 5),
      event('b', participants: 40),
      event('c', featured: true, participants: 1),
      event('d', participants: 5),
    ], now);

    expect(live.map((e) => e.id), ['c', 'b', 'a', 'd']);
  });
}
