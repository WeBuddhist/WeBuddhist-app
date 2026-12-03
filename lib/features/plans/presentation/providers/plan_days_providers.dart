import 'package:fpdart/fpdart.dart';
import 'package:flutter_pecha/core/cache/screen_cache/screen_cache_notifier.dart';
import 'package:flutter_pecha/core/error/failures.dart';
import 'package:flutter_pecha/features/plans/data/models/plan_days_model.dart';
import 'package:flutter_pecha/features/plans/domain/day_lock.dart';
import 'package:flutter_pecha/features/plans/presentation/providers/use_case_providers.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

// Stored plan days are the first state, then each refresh. Auto-disposed so
// reopening a plan fetches again: the author can change a day's lock any time.
final planDaysByPlanIdFutureProvider = AsyncNotifierProvider.autoDispose.family<
  AutoDisposeScreenCacheFamilyNotifier<
    List<PlanDaysModel>,
    Either<Failure, List<PlanDaysModel>>,
    String
  >,
  Either<Failure, List<PlanDaysModel>>,
  String
>(() {
  return AutoDisposeScreenCacheFamilyNotifier((ref, planId, bind) {
    final repository = ref.watch(planDaysDomainRepositoryProvider);
    final stored = ref.watch(plansLocalDatasourceProvider).readPlanDays(planId);
    return bind.stream(
      stored == null ? null : Right(stored),
      repository.watchPlanDaysByPlanId(planId),
    );
  });
});

// Plan days params
class PlanDaysParams {
  final String planId;
  final int dayNumber;
  const PlanDaysParams({required this.planId, required this.dayNumber});

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is PlanDaysParams &&
          runtimeType == other.runtimeType &&
          planId == other.planId &&
          dayNumber == other.dayNumber;

  @override
  int get hashCode => planId.hashCode ^ dayNumber.hashCode;
}

// Stored day content is the first state, then each refresh. Auto-disposed so a
// refused (locked) day is asked for again when the reader returns to it.
final planDayContentFutureProvider = AsyncNotifierProvider.autoDispose.family<
  AutoDisposeScreenCacheFamilyNotifier<
    PlanDaysModel,
    Either<Failure, PlanDaysModel>,
    PlanDaysParams
  >,
  Either<Failure, PlanDaysModel>,
  PlanDaysParams
>(() {
  return AutoDisposeScreenCacheFamilyNotifier((ref, params, bind) {
    final repository = ref.watch(planDaysDomainRepositoryProvider);
    final stored = ref
        .watch(plansLocalDatasourceProvider)
        .readPlanDayContent(params.planId, params.dayNumber);
    return bind.stream(
      stored == null ? null : Right(stored),
      repository.watchDayContent(params.planId, params.dayNumber),
    );
  });
});

/// Author locks of a plan's stored days, by day number; empty until the plan
/// has been opened. Reads storage only, so a list of plan cards makes no
/// requests. Follows later saves.
final storedPlanDayLocksProvider = Provider.autoDispose
    .family<Map<int, DayLock>, String>((ref, planId) {
      final local = ref.watch(plansLocalDatasourceProvider);
      final sub = local
          .watchKey(local.planDaysKey(planId))
          .listen((_) => ref.invalidateSelf());
      ref.onDispose(sub.cancel);
      return {
        for (final day in local.readPlanDays(planId) ?? const <PlanDaysModel>[])
          day.dayNumber: day.lock,
      };
    });
