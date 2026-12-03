import 'package:flutter_pecha/features/plans/data/models/plan_days_model.dart';
import 'package:flutter_pecha/features/plans/data/models/response/user_plan_day_detail_response.dart';
import 'package:flutter_pecha/features/plans/domain/day_lock.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final unlocksAt = DateTime.utc(2026, 12, 8, 5);
  final before = unlocksAt.subtract(const Duration(minutes: 1));
  final after = unlocksAt.add(const Duration(minutes: 1));

  group('dayLockModeFromJson', () {
    test('maps the three known modes', () {
      expect(dayLockModeFromJson('OPEN'), DayLockMode.open);
      expect(dayLockModeFromJson('LOCKED'), DayLockMode.locked);
      expect(dayLockModeFromJson('LOCKED_UNTIL'), DayLockMode.lockedUntil);
    });

    test('null, unknown and wrong-type values mean no lock', () {
      expect(dayLockModeFromJson(null), isNull);
      expect(dayLockModeFromJson('LOCKED_FOREVER'), isNull);
      expect(dayLockModeFromJson('locked'), isNull);
      expect(dayLockModeFromJson(3), isNull);
    });

    test('round-trips through dayLockModeToJson', () {
      for (final mode in [...DayLockMode.values, null]) {
        expect(dayLockModeFromJson(dayLockModeToJson(mode)), mode);
      }
    });
  });

  group('unlocksAtFromJson', () {
    test('parses an ISO date-time with zone', () {
      expect(unlocksAtFromJson('2026-12-08T05:00:00Z'), unlocksAt);
      expect(unlocksAtFromJson('2026-12-08T10:30:00+05:30'), unlocksAt);
    });

    test('null or malformed gives null', () {
      expect(unlocksAtFromJson(null), isNull);
      expect(unlocksAtFromJson('next tuesday'), isNull);
      expect(unlocksAtFromJson(12), isNull);
    });
  });

  group('isDayLocked', () {
    bool locked(DayLock lock, {required bool rule, DateTime? now}) =>
        isDayLocked(lock: lock, lockedByTodaysRule: rule, now: now);

    test('no lock keeps the calendar rule', () {
      expect(locked(DayLock.none, rule: true), isTrue);
      expect(locked(DayLock.none, rule: false), isFalse);
    });

    test('OPEN is open even when the calendar rule would lock it', () {
      const lock = DayLock(mode: DayLockMode.open);
      expect(locked(lock, rule: true), isFalse);
    });

    test('LOCKED is locked even when the calendar rule would open it', () {
      const lock = DayLock(mode: DayLockMode.locked);
      expect(locked(lock, rule: false), isTrue);
    });

    test('LOCKED_UNTIL is locked before unlocks_at and open from it', () {
      final lock = DayLock(
        mode: DayLockMode.lockedUntil,
        unlocksAt: unlocksAt,
      );
      expect(locked(lock, rule: false, now: before), isTrue);
      expect(locked(lock, rule: true, now: unlocksAt), isFalse);
      expect(locked(lock, rule: true, now: after), isFalse);
    });

    test('LOCKED_UNTIL with no unlocks_at stays locked', () {
      const lock = DayLock(mode: DayLockMode.lockedUntil);
      expect(locked(lock, rule: false, now: after), isTrue);
    });
  });

  group('lockedByCalendar', () {
    final start = DateTime(2026, 12, 1, 9);
    bool rule(
      int day, {
      bool lockFutureDays = true,
      int preview = 0,
      required DateTime now,
    }) => lockedByCalendar(
      startDate: start,
      dayNumber: day,
      lockFutureDays: lockFutureDays,
      previewUnlockDayCount: preview,
      now: now,
    );

    test('a day opens on its local calendar date', () {
      final dec3Morning = DateTime(2026, 12, 3, 0, 1);
      expect(rule(3, now: dec3Morning), isFalse);
      expect(rule(4, now: dec3Morning), isTrue);
      expect(rule(1, now: dec3Morning), isFalse);
    });

    test('never locks when lockFutureDays is off', () {
      expect(rule(30, lockFutureDays: false, now: start), isFalse);
    });

    test('preview days open early', () {
      expect(rule(10, preview: 10, now: start), isFalse);
      expect(rule(11, preview: 10, now: start), isTrue);
    });
  });

  group('nextUnlockAt', () {
    test('is the soonest future unlocks_at of LOCKED_UNTIL days', () {
      final soon = before.add(const Duration(seconds: 30));
      final locks = [
        DayLock.none,
        const DayLock(mode: DayLockMode.locked),
        DayLock(mode: DayLockMode.lockedUntil, unlocksAt: unlocksAt),
        DayLock(mode: DayLockMode.lockedUntil, unlocksAt: soon),
        DayLock(mode: DayLockMode.lockedUntil, unlocksAt: before),
      ];
      expect(nextUnlockAt(locks, now: before), soon);
    });

    test('null when nothing is waiting to open', () {
      final locks = [
        DayLock(mode: DayLockMode.lockedUntil, unlocksAt: unlocksAt),
        const DayLock(mode: DayLockMode.open),
      ];
      expect(nextUnlockAt(locks, now: unlocksAt), isNull);
      expect(nextUnlockAt(const [], now: before), isNull);
    });
  });

  group('daysOpenedSince', () {
    test('lists the refused days whose timed lock has passed', () {
      final serverLocks = {
        2: DayLock(mode: DayLockMode.lockedUntil, unlocksAt: unlocksAt),
        3: DayLock(mode: DayLockMode.lockedUntil, unlocksAt: after),
        4: const DayLock(mode: DayLockMode.locked),
      };
      expect(daysOpenedSince(serverLocks, now: before), isEmpty);
      expect(daysOpenedSince(serverLocks, now: unlocksAt), {2});
      expect(
        daysOpenedSince(serverLocks, now: after.add(const Duration(days: 1))),
        {2, 3},
      );
    });
  });

  group('dayLockFromErrorBody', () {
    test('reads a DAY_LOCKED refusal', () {
      final lock = dayLockFromErrorBody({
        'detail': {
          'error': 'Forbidden',
          'code': 'DAY_LOCKED',
          'lock_mode': 'LOCKED_UNTIL',
          'unlocks_at': '2026-12-08T05:00:00Z',
        },
      });
      expect(
        lock,
        DayLock(mode: DayLockMode.lockedUntil, unlocksAt: unlocksAt),
      );
    });

    test('a refusal with an odd mode or no date still reads as locked', () {
      for (final detail in [
        {'code': 'DAY_LOCKED', 'lock_mode': 'SOMETHING_NEW'},
        {'code': 'DAY_LOCKED', 'lock_mode': 'OPEN'},
        {'code': 'DAY_LOCKED', 'lock_mode': 'LOCKED_UNTIL'},
        {'code': 'DAY_LOCKED'},
      ]) {
        expect(
          dayLockFromErrorBody({'detail': detail}),
          const DayLock(mode: DayLockMode.locked),
          reason: '$detail',
        );
      }
    });

    test('anything else is not a day lock', () {
      expect(dayLockFromErrorBody(null), isNull);
      expect(dayLockFromErrorBody('Forbidden'), isNull);
      expect(dayLockFromErrorBody({'detail': 'Forbidden'}), isNull);
      expect(
        dayLockFromErrorBody({
          'detail': {'code': 'NOT_A_MEMBER'},
        }),
        isNull,
      );
    });
  });

  group('day DTOs carry the lock', () {
    final lockedJson = {
      'id': 'd4',
      'day_number': 4,
      'lock_mode': 'LOCKED_UNTIL',
      'unlocks_at': '2026-12-08T05:00:00Z',
    };

    test('PlanDaysModel parses and round-trips the lock', () {
      final day = PlanDaysModel.fromJson(lockedJson);
      expect(day.lockMode, DayLockMode.lockedUntil);
      expect(day.unlocksAt, unlocksAt);

      final again = PlanDaysModel.fromJson(day.toJson());
      expect(again.lock, day.lock);
    });

    test('PlanDaysModel with no lock fields has no lock', () {
      final day = PlanDaysModel.fromJson({'id': 'd1', 'day_number': 1});
      expect(day.lock, DayLock.none);
      expect(PlanDaysModel.fromJson(day.toJson()).lock, DayLock.none);
    });

    test('UserPlanDayDetailResponse parses and round-trips the lock', () {
      final day = UserPlanDayDetailResponse.fromJson({
        ...lockedJson,
        'tasks': <dynamic>[],
        'is_completed': false,
      });
      expect(
        day.lock,
        DayLock(mode: DayLockMode.lockedUntil, unlocksAt: unlocksAt),
      );

      final again = UserPlanDayDetailResponse.fromJson(day.toJson());
      expect(again.lock, day.lock);
    });
  });
}
