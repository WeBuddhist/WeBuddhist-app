import 'package:flutter_pecha/core/utils/event_live_window.dart';

/// A Buddhist observance or festival happening today.
class TodayEvent {
  final String id;
  final String name;
  final String? description;
  final DateTime? startDate;
  final DateTime? endDate;

  /// IANA zone such as "Asia/Kolkata"; null falls back to device time.
  final String? timezone;

  /// Daily window as "HH:mm" in [timezone]; null means all day.
  final String? startTime;
  final String? endTime;

  /// Avatar of the group hosting the event; null shows a placeholder.
  final String? groupAvatarUrl;

  const TodayEvent({
    required this.id,
    required this.name,
    this.description,
    this.startDate,
    this.endDate,
    this.timezone,
    this.startTime,
    this.endTime,
    this.groupAvatarUrl,
  });

  /// True while [now] is inside the event's dates and its daily window.
  bool isActiveAt(DateTime now) => isEventLiveAt(
    now: now,
    startDate: startDate,
    endDate: endDate,
    timezone: timezone,
    startTime: startTime,
    endTime: endTime,
  );
}
