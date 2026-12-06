import 'package:timezone/timezone.dart' as tz;

/// True while [now] is inside an event's dates and its daily window.
///
/// [startTime] and [endTime] are "HH:mm" in [timezone] (an IANA zone such as
/// "Asia/Kolkata"). A missing or empty window means the event runs all day; a
/// window whose end is before its start runs past midnight. An unknown zone,
/// or a tz database that is not loaded, falls back to device time.
bool isEventLiveAt({
  required DateTime now,
  DateTime? startDate,
  DateTime? endDate,
  String? timezone,
  String? startTime,
  String? endTime,
}) {
  final instant = now.toUtc();
  if (startDate != null && instant.isBefore(startDate.toUtc())) return false;
  if (endDate != null && instant.isAfter(endDate.toUtc())) return false;

  final start = _minutesOfDay(startTime);
  final end = _minutesOfDay(endTime);
  if (start == null || end == null || start == end) return true;

  final zoned = _inZone(now, timezone);
  final current = zoned.hour * 60 + zoned.minute;
  if (start < end) return current >= start && current < end;
  return current >= start || current < end;
}

DateTime _inZone(DateTime now, String? zone) {
  if (zone != null && zone.isNotEmpty) {
    try {
      return tz.TZDateTime.from(now, tz.getLocation(zone));
    } catch (_) {
      // Unknown zone or tz database not loaded; use device time.
    }
  }
  return now.toLocal();
}

int? _minutesOfDay(String? value) {
  if (value == null) return null;
  final parts = value.split(':');
  if (parts.length < 2) return null;
  final hour = int.tryParse(parts[0]);
  final minute = int.tryParse(parts[1]);
  if (hour == null || minute == null) return null;
  return hour * 60 + minute;
}
