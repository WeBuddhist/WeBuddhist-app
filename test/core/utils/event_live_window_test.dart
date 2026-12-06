import 'package:flutter_pecha/core/utils/event_live_window.dart';
import 'package:flutter_pecha/features/group_profile/domain/entities/group_event.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:timezone/data/latest.dart' as tz;

void main() {
  setUpAll(tz.initializeTimeZones);

  bool liveAt(DateTime now) => isEventLiveAt(
    now: now,
    startDate: DateTime.utc(2026, 12, 3, 1, 30),
    endDate: DateTime.utc(2026, 12, 12, 11, 30),
    timezone: 'Asia/Kolkata',
    startTime: '07:00',
    endTime: '17:00',
  );

  test('live inside the dates and the daily window', () {
    // 10:00 IST == 04:30 UTC
    expect(liveAt(DateTime.utc(2026, 12, 4, 4, 30)), isTrue);
  });

  test('not live inside the dates but outside the daily window', () {
    // 20:00 IST == 14:30 UTC: the backend's date match alone would list it.
    expect(liveAt(DateTime.utc(2026, 12, 4, 14, 30)), isFalse);
  });

  test('not live outside the dates', () {
    expect(liveAt(DateTime.utc(2026, 12, 2, 4, 30)), isFalse);
    expect(liveAt(DateTime.utc(2026, 12, 13, 4, 30)), isFalse);
  });

  test('a window crossing midnight runs past it', () {
    bool night(DateTime now) => isEventLiveAt(
      now: now,
      timezone: 'UTC',
      startTime: '22:00',
      endTime: '02:00',
    );
    expect(night(DateTime.utc(2026, 12, 4, 23)), isTrue);
    expect(night(DateTime.utc(2026, 12, 4, 1)), isTrue);
    expect(night(DateTime.utc(2026, 12, 4, 12)), isFalse);
  });

  test('no window means all day', () {
    expect(isEventLiveAt(now: DateTime.utc(2026, 12, 4, 23)), isTrue);
  });

  test('GroupEvent.isLiveAt uses the event window', () {
    const event = GroupEvent(
      id: 'e1',
      groupId: 'g1',
      timezone: 'Asia/Kolkata',
      startTime: '07:00',
      endTime: '17:00',
    );
    expect(event.isLiveAt(DateTime.utc(2026, 12, 4, 4, 30)), isTrue);
    expect(event.isLiveAt(DateTime.utc(2026, 12, 4, 14, 30)), isFalse);
  });
}
