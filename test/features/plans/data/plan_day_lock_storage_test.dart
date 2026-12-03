import 'dart:io';

import 'package:flutter_pecha/features/plans/data/datasource/plans_local_datasource.dart';
import 'package:flutter_pecha/features/plans/data/models/plan_days_model.dart';
import 'package:flutter_pecha/features/plans/data/utils/plan_utils.dart';
import 'package:flutter_pecha/features/plans/domain/day_lock.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive_flutter/hive_flutter.dart';

void main() {
  group('savePlanDayLock', () {
    late Directory dir;
    final local = PlansLocalDatasource();

    setUp(() async {
      dir = await Directory.systemTemp.createTemp('plan_day_lock');
      Hive.init(dir.path);
      await PlansLocalDatasource.init();
    });

    tearDown(() async {
      await Hive.close();
      await dir.delete(recursive: true);
    });

    test("a fetched day's lock replaces the stored list's", () async {
      await local.savePlanDays('p1', [
        PlanDaysModel(id: 'd1', dayNumber: 1, lockMode: DayLockMode.locked),
        PlanDaysModel(
          id: 'd2',
          dayNumber: 2,
          title: 'Two',
          lockMode: DayLockMode.locked,
        ),
      ]);

      await local.savePlanDayLock(
        'p1',
        2,
        const DayLock(mode: DayLockMode.open),
      );
      var days = local.readPlanDays('p1')!;
      expect(days[0].lock.mode, DayLockMode.locked);
      expect(days[1].lock.mode, DayLockMode.open);
      expect(days[1].title, 'Two');

      await local.savePlanDayLock('p1', 2, DayLock.none);
      days = local.readPlanDays('p1')!;
      expect(days[1].lock, DayLock.none);
    });

    test('does nothing without a stored list', () async {
      await local.savePlanDayLock('p1', 2, DayLock.none);
      expect(local.readPlanDays('p1'), isNull);
    });
  });

  test('locked days are not missed', () {
    final now = DateTime.now();
    final start = DateTime(now.year, now.month, now.day - 4);
    expect(PlanUtils.calculateMissedDays(start, 10, const {1: true}), 3);
    expect(
      PlanUtils.calculateMissedDays(
        start,
        10,
        const {1: true},
        lockedDays: const {3, 8},
      ),
      2,
    );
  });
}
