import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_pecha/core/error/exceptions.dart';
import 'package:flutter_pecha/core/error/failures.dart';

/// How the author locked a plan day in Studio.
///
/// A day with no lock (`lock_mode: null`) has no [DayLockMode]: it follows the
/// calendar rule instead (see [lockedByCalendar]).
enum DayLockMode {
  /// Always open, even before its calendar date.
  open,

  /// Closed until the author changes it.
  locked,

  /// Closed until `unlocks_at`, then open. The same moment for every user.
  lockedUntil,
}

/// Parses the API's `lock_mode`. A missing or unknown value gives null, which
/// keeps the calendar rule, so a mode added later never locks a day by mistake.
DayLockMode? dayLockModeFromJson(Object? value) => switch (value) {
  'OPEN' => DayLockMode.open,
  'LOCKED' => DayLockMode.locked,
  'LOCKED_UNTIL' => DayLockMode.lockedUntil,
  _ => null,
};

/// The API's `lock_mode` for [mode]; null when there is no lock.
String? dayLockModeToJson(DayLockMode? mode) => switch (mode) {
  DayLockMode.open => 'OPEN',
  DayLockMode.locked => 'LOCKED',
  DayLockMode.lockedUntil => 'LOCKED_UNTIL',
  null => null,
};

/// Parses the API's `unlocks_at`. A missing or malformed value gives null.
DateTime? unlocksAtFromJson(Object? value) =>
    value is String ? DateTime.tryParse(value) : null;

/// A day's author lock: the mode and, for [DayLockMode.lockedUntil], when it
/// opens.
@immutable
class DayLock {
  final DayLockMode? mode;
  final DateTime? unlocksAt;

  const DayLock({this.mode, this.unlocksAt});

  static const none = DayLock();

  /// Whether the author set a lock that closes the day at [now].
  ///
  /// False for no lock and for [DayLockMode.open]; those defer to, or override,
  /// the calendar rule (see [isDayLocked]).
  bool isClosedByAuthor({DateTime? now}) => switch (mode) {
    DayLockMode.locked => true,
    DayLockMode.lockedUntil =>
      unlocksAt == null || (now ?? DateTime.now()).isBefore(unlocksAt!),
    DayLockMode.open || null => false,
  };

  @override
  bool operator ==(Object other) =>
      other is DayLock && other.mode == mode && other.unlocksAt == unlocksAt;

  @override
  int get hashCode => Object.hash(mode, unlocksAt);

  @override
  String toString() => 'DayLock($mode, $unlocksAt)';
}

/// Whether a day is closed to the reader.
///
/// The author's lock wins. With no lock, [lockedByTodaysRule] (the calendar
/// rule, [lockedByCalendar]) decides. A [DayLockMode.lockedUntil] day with no
/// `unlocks_at` stays locked: the backend never sends that, and opening it
/// would show content the author meant to hide.
bool isDayLocked({
  required DayLock lock,
  required bool lockedByTodaysRule,
  DateTime? now,
}) => switch (lock.mode) {
  DayLockMode.open => false,
  DayLockMode.locked || DayLockMode.lockedUntil => lock.isClosedByAuthor(
    now: now,
  ),
  null => lockedByTodaysRule,
};

/// The calendar rule used when the author set no lock: a day opens on its
/// date (start date + day number - 1, in local time), except days
/// `1..previewUnlockDayCount`, which a series' first plan opens early.
bool lockedByCalendar({
  required DateTime startDate,
  required int dayNumber,
  required bool lockFutureDays,
  int previewUnlockDayCount = 0,
  DateTime? now,
}) {
  if (!lockFutureDays || dayNumber <= previewUnlockDayCount) return false;
  final start = _dateOnly(startDate.toLocal());
  final today = _dateOnly(now ?? DateTime.now());
  final dayDate = DateTime(start.year, start.month, start.day + dayNumber - 1);
  return dayDate.isAfter(today);
}

/// The soonest `unlocks_at` after [now] among [locks], or null when none is
/// waiting to open. Screens schedule a rebuild for that moment, so a
/// [DayLockMode.lockedUntil] day opens on time without a refresh.
DateTime? nextUnlockAt(Iterable<DayLock> locks, {DateTime? now}) {
  final at = now ?? DateTime.now();
  DateTime? next;
  for (final lock in locks) {
    final unlocksAt = lock.unlocksAt;
    if (lock.mode != DayLockMode.lockedUntil || unlocksAt == null) continue;
    if (!unlocksAt.isAfter(at)) continue;
    if (next == null || unlocksAt.isBefore(next)) next = unlocksAt;
  }
  return next;
}

/// The days in [serverLocks] (403 `DAY_LOCKED` refusals, by day number) whose
/// lock no longer closes them at [now]. Their cached refusal must be fetched
/// again, selected or not, or the day stays locked when the reader returns.
Set<int> daysOpenedSince(Map<int, DayLock> serverLocks, {DateTime? now}) => {
  for (final MapEntry(key: day, value: lock) in serverLocks.entries)
    if (!lock.isClosedByAuthor(now: now)) day,
};

/// Reads the lock from a 403 body:
/// `{"detail": {"code": "DAY_LOCKED", "lock_mode": ..., "unlocks_at": ...}}`.
///
/// Null when the body is not a `DAY_LOCKED` refusal. An unknown `lock_mode` in
/// a refusal still counts as locked ([DayLockMode.locked]): the server said no.
DayLock? dayLockFromErrorBody(Object? body) {
  if (body is! Map) return null;
  final detail = body['detail'];
  if (detail is! Map || detail['code'] != 'DAY_LOCKED') return null;
  final mode = dayLockModeFromJson(detail['lock_mode']);
  final unlocksAt = unlocksAtFromJson(detail['unlocks_at']);
  return DayLock(
    mode:
        mode == null || mode == DayLockMode.open
            ? DayLockMode.locked
            : mode == DayLockMode.lockedUntil && unlocksAt == null
            ? DayLockMode.locked
            : mode,
    unlocksAt: mode == DayLockMode.lockedUntil ? unlocksAt : null,
  );
}

/// The lock that closes a day right now, or null when the day is open to read.
///
/// [listLock] comes from the days list and [detailLock] from the day itself.
/// Either can be a cached copy, so the day stays closed if either says so. A
/// fetched day writes its lock into the list, so a stale list opens with it.
DayLock? closingLock({DayLock? listLock, DayLock? detailLock, DateTime? now}) {
  for (final lock in [detailLock, listLock]) {
    if (lock != null && lock.isClosedByAuthor(now: now)) return lock;
  }
  return null;
}

/// The day's lock when [error] is a 403 `DAY_LOCKED` refusal, else null.
DayLock? dayLockFromDioException(DioException error) =>
    error.response?.statusCode == 403
        ? dayLockFromErrorBody(error.response?.data)
        : null;

/// The server refused a day's content because it is locked (403
/// `DAY_LOCKED`). Not an error to the reader: the app shows the locked screen.
class DayLockedException extends AppException {
  final DayLock lock;

  const DayLockedException(this.lock) : super('Day locked');
}

/// [DayLockedException] as a repository failure.
class DayLockedFailure extends Failure {
  final DayLock lock;

  const DayLockedFailure(this.lock) : super('Day locked');

  @override
  List<Object> get props => [message, lock];
}

DateTime _dateOnly(DateTime d) => DateTime(d.year, d.month, d.day);
