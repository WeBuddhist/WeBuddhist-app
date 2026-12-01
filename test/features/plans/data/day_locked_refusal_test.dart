import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_pecha/core/error/exceptions.dart';
import 'package:flutter_pecha/core/network/interceptors/error_interceptor.dart';
import 'package:flutter_pecha/core/utils/app_logger.dart';
import 'package:flutter_pecha/features/plans/data/datasource/plan_days_remote_datasource.dart';
import 'package:flutter_pecha/features/plans/data/datasource/plans_local_datasource.dart';
import 'package:flutter_pecha/features/plans/data/datasource/user_plans_remote_datasource.dart';
import 'package:flutter_pecha/features/plans/data/models/plan_days_model.dart';
import 'package:flutter_pecha/features/plans/data/models/response/user_plan_day_detail_response.dart';
import 'package:flutter_pecha/features/plans/data/repositories/plan_days_repository.dart';
import 'package:flutter_pecha/features/plans/data/repositories/user_plans_repository.dart';
import 'package:flutter_pecha/features/plans/domain/day_lock.dart';
import 'package:flutter_test/flutter_test.dart';

/// 403 `DAY_LOCKED` body as the backend will send it.
const _dayLockedBody = {
  'detail': {
    'error': 'Forbidden',
    'code': 'DAY_LOCKED',
    'lock_mode': 'LOCKED_UNTIL',
    'unlocks_at': '2026-12-08T05:00:00Z',
  },
};

final _expectedLock = DayLock(
  mode: DayLockMode.lockedUntil,
  unlocksAt: DateTime.utc(2026, 12, 8, 5),
);

class _Adapter implements HttpClientAdapter {
  _Adapter(this.statusCode, this.body);

  final int statusCode;
  final Object body;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async => ResponseBody.fromString(
    jsonEncode(body),
    statusCode,
    headers: {
      Headers.contentTypeHeader: [Headers.jsonContentType],
    },
  );

  @override
  void close({bool force = false}) {}
}

/// A Dio like the app's: the [ErrorInterceptor] maps every 403 to
/// "Forbidden", so the lock must be read before that loses it.
Dio _dio(int statusCode, Object body) =>
    Dio(BaseOptions(baseUrl: 'https://example.test'))
      ..httpClientAdapter = _Adapter(statusCode, body)
      ..interceptors.add(ErrorInterceptor(AppLogger('test')));

class _FakeLocal extends PlansLocalDatasource {
  PlanDaysModel? dayContent;
  UserPlanDayDetailResponse? userDay;
  final deleted = <String>[];

  @override
  Future<String?> currentUserId() async => 'user-1';

  @override
  PlanDaysModel? readPlanDayContent(String planId, int dayNumber) =>
      dayContent;

  @override
  Future<void> savePlanDayContent(
    String planId,
    int dayNumber,
    PlanDaysModel day,
  ) async => dayContent = day;

  @override
  Future<void> deletePlanDayContent(String planId, int dayNumber) async {
    dayContent = null;
    deleted.add('plan_day_content:$planId:$dayNumber');
  }

  @override
  UserPlanDayDetailResponse? readUserPlanDay(
    String userId,
    String planId,
    int dayNumber,
  ) => userDay;

  @override
  Future<void> deleteUserPlanDay(
    String userId,
    String planId,
    int dayNumber,
  ) async {
    userDay = null;
    deleted.add('user_plan_day:$userId:$planId:$dayNumber');
  }

  /// Set to simulate a later cache write, e.g. a days-list save re-filling
  /// the day after the refusal dropped it.
  PlanDaysModel? refillOnWatch;

  @override
  Stream<void> watchKey(String key) async* {
    final refill = refillOnWatch;
    if (refill == null) return;
    dayContent = refill;
    yield null;
  }
}

void main() {
  group('datasources read the lock off a 403', () {
    test('preview day: DAY_LOCKED becomes DayLockedException', () async {
      final source = PlanDaysRemoteDatasource(dio: _dio(403, _dayLockedBody));
      await expectLater(
        source.getDayContent('p1', 4),
        throwsA(
          isA<DayLockedException>().having(
            (e) => e.lock,
            'lock',
            _expectedLock,
          ),
        ),
      );
    });

    test('enrolled day: DAY_LOCKED becomes DayLockedException', () async {
      final source = UserPlansRemoteDatasource(dio: _dio(403, _dayLockedBody));
      await expectLater(
        source.fetchUserPlanDayContent('p1', 4),
        throwsA(
          isA<DayLockedException>().having(
            (e) => e.lock,
            'lock',
            _expectedLock,
          ),
        ),
      );
    });

    test('any other 403 is still Forbidden', () async {
      final body = {'detail': 'Forbidden'};
      await expectLater(
        PlanDaysRemoteDatasource(dio: _dio(403, body)).getDayContent('p1', 4),
        throwsA(isA<AuthorizationException>()),
      );
      await expectLater(
        UserPlansRemoteDatasource(
          dio: _dio(403, body),
        ).fetchUserPlanDayContent('p1', 4),
        throwsA(
          isA<DioException>().having(
            (e) => e.error,
            'error',
            isA<AuthorizationException>(),
          ),
        ),
      );
    });
  });

  group('repositories report the lock and drop the cached day', () {
    test('preview: a cached day is followed by DayLockedFailure', () async {
      final local =
          _FakeLocal()
            ..dayContent = PlanDaysModel(id: 'd4', dayNumber: 4, tasks: []);
      final repo = PlanDaysRepository(
        planDaysRemoteDatasource: PlanDaysRemoteDatasource(
          dio: _dio(403, _dayLockedBody),
        ),
        local: local,
      );

      final results = await repo.watchDayContent('p1', 4).toList();

      expect(results, hasLength(2));
      expect(results.first.isRight(), isTrue);
      expect(
        results.last.getLeft().toNullable(),
        DayLockedFailure(_expectedLock),
      );
      expect(local.dayContent, isNull);
      expect(local.deleted, ['plan_day_content:p1:4']);
    });

    // A stale days list re-saves the day without its lock; that copy must not
    // replace the refusal.
    test('preview: a later cache write does not undo the lock', () async {
      final local =
          _FakeLocal()
            ..refillOnWatch = PlanDaysModel(id: 'd4', dayNumber: 4, tasks: []);
      final repo = PlanDaysRepository(
        planDaysRemoteDatasource: PlanDaysRemoteDatasource(
          dio: _dio(403, _dayLockedBody),
        ),
        local: local,
      );

      final results = await repo.watchDayContent('p1', 4).toList();

      expect(results, hasLength(1));
      expect(
        results.single.getLeft().toNullable(),
        DayLockedFailure(_expectedLock),
      );
    });

    test('preview: refresh returns DayLockedFailure', () async {
      final local = _FakeLocal();
      final repo = PlanDaysRepository(
        planDaysRemoteDatasource: PlanDaysRemoteDatasource(
          dio: _dio(403, _dayLockedBody),
        ),
        local: local,
      );

      final result = await repo.refreshDayContent('p1', 4);

      expect(result.getLeft().toNullable(), DayLockedFailure(_expectedLock));
      expect(local.deleted, ['plan_day_content:p1:4']);
    });

    test('enrolled: a cached day is followed by DayLockedFailure', () async {
      final local =
          _FakeLocal()
            ..userDay = UserPlanDayDetailResponse(
              id: 'd4',
              dayNumber: 4,
              tasks: const [],
              isCompleted: false,
            );
      final repo = UserPlansRepository(
        userPlansRemoteDatasource: UserPlansRemoteDatasource(
          dio: _dio(403, _dayLockedBody),
        ),
        local: local,
      );

      final results = await repo.watchUserPlanDayContent('p1', 4).toList();

      expect(results, hasLength(2));
      expect(results.first.isRight(), isTrue);
      expect(
        results.last.getLeft().toNullable(),
        DayLockedFailure(_expectedLock),
      );
      expect(local.deleted, ['user_plan_day:user-1:p1:4']);
    });

    test('enrolled: refresh returns DayLockedFailure', () async {
      final local = _FakeLocal();
      final repo = UserPlansRepository(
        userPlansRemoteDatasource: UserPlansRemoteDatasource(
          dio: _dio(403, _dayLockedBody),
        ),
        local: local,
      );

      final result = await repo.refreshUserPlanDayContent('p1', 4);

      expect(result.getLeft().toNullable(), DayLockedFailure(_expectedLock));
      expect(local.deleted, ['user_plan_day:user-1:p1:4']);
    });
  });

  group('closingLock', () {
    const locked = DayLock(mode: DayLockMode.locked);
    const open = DayLock(mode: DayLockMode.open);

    test('closed if either copy says so', () {
      expect(closingLock(listLock: locked, detailLock: open), locked);
      expect(closingLock(listLock: open, detailLock: locked), locked);
      expect(closingLock(listLock: locked), locked);
    });

    test('open when neither closes it', () {
      expect(closingLock(listLock: open, detailLock: DayLock.none), isNull);
      expect(closingLock(), isNull);
    });
  });
}
