import 'package:flutter/material.dart';
import 'package:flutter_pecha/core/constants/app_assets.dart';
import 'package:flutter_pecha/core/extensions/context_ext.dart';
import 'package:flutter_pecha/core/l10n/generated/app_localizations.dart';
import 'package:flutter_pecha/core/theme/app_colors.dart';
import 'package:flutter_pecha/core/utils/tibetan_numerals.dart';
import 'package:flutter_pecha/features/plans/data/models/user/user_subtasks_dto.dart';
import 'package:flutter_pecha/features/plans/data/models/user/user_tasks_dto.dart';
import 'package:flutter_pecha/features/plans/presentation/widgets/plan_navigation/plan_subtask_completion.dart';
import 'package:flutter_pecha/features/timer/domain/entities/preset_timer.dart';
import 'package:flutter_pecha/features/timer/presentation/models/active_timer_args.dart';
import 'package:go_router/go_router.dart';

/// A timer's length for its row, e.g. "10 min" or "1hr 30min", in the
/// app's units.
String planTimerLengthLabel(
  int durationMs,
  AppLocalizations l10n, {
  bool tibetan = false,
}) {
  final label = PresetTimer.formatLabel(
    durationMs,
    hours: l10n.timer_duration_hr,
    minutes: l10n.timer_min,
    seconds: l10n.timer_duration_sec,
  );
  return tibetan ? toTibetanDigits(label) : label;
}

/// The timer a plan's TIMER subtask runs. The empty id keeps the session out
/// of the stop API: a subtask id is not a saved timer, so reporting it would
/// fail with "Timer not found". Bells and ambient sound keep the defaults.
PresetTimer planSubtaskTimer({required String name, required int durationMs}) =>
    PresetTimer(id: '', name: name, durationMs: durationMs);

/// Opens the timer screen for a plan's TIMER subtask. [onRanToEnd] runs when
/// the bell rings (not when saved early, discarded or cancelled).
Future<void> openPlanTimer(
  BuildContext context, {
  required String name,
  required int durationMs,
  VoidCallback? onRanToEnd,
}) => context.push<void>(
  '/home/timers/active',
  extra: ActiveTimerArgs(
    timer: planSubtaskTimer(name: name, durationMs: durationMs),
    onRanToEnd: onRanToEnd,
  ),
);

/// Runs an enrolled task's [timer] and completes its subtask when the bell
/// rings, so leaving or losing the finished screen doesn't lose it. The plan
/// day refreshes only after the screen closes, so the day-completed sheet
/// never opens over the timer. A null [completion] completes nothing.
Future<void> runPlanTimer(
  BuildContext context, {
  required UserTasksDto task,
  required UserSubtasksDto timer,
  required PlanSubtaskCompletionService? completion,
  required String? planId,
  required int? dayNumber,
}) async {
  final durationMs = timer.timerDurationMs;
  if (durationMs == null) return;
  Future<bool>? completing;
  await openPlanTimer(
    context,
    name: task.title.trim().isNotEmpty ? task.title : context.l10n.home_timer,
    durationMs: durationMs,
    onRanToEnd: () {
      if (completion == null || planId == null || dayNumber == null) return;
      if (timer.isCompleted) return;
      completing = completion.completeTimer(
        planId: planId,
        dayNumber: dayNumber,
        subtaskId: timer.id,
      );
    },
  );
  final pending = completing;
  if (pending != null && await pending) {
    completion?.refreshPlanDay(planId, dayNumber);
  }
}

/// A timer subtask under its task's title: "⏱ 10 min", with the author's
/// note below when there is one. Tapping it starts the timer.
class PlanTimerRow extends StatelessWidget {
  const PlanTimerRow({
    super.key,
    required this.durationMs,
    this.note,
    this.isCompleted = false,
    required this.onTap,
  });

  final int durationMs;
  final String? note;
  final bool isCompleted;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final muted = isDark ? AppColors.textSubtleDark : AppColors.textSecondary;
    final note = this.note?.trim();
    final length = planTimerLengthLabel(
      durationMs,
      context.l10n,
      tibetan: context.isTibetanLocale,
    );

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(8),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 6),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(
                isCompleted ? AppAssets.check : AppAssets.homeTimer,
                size: 18,
                color: muted,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      length,
                      strutStyle: context.tibetanStrutStyle(14),
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    if (note != null && note.isNotEmpty) ...[
                      const SizedBox(height: 2),
                      Text(
                        note,
                        strutStyle: context.tibetanStrutStyle(13),
                        style: TextStyle(fontSize: 13, color: muted),
                      ),
                    ],
                  ],
                ),
              ),
              Icon(AppAssets.caretRight, size: 14, color: muted),
            ],
          ),
        ),
      ),
    );
  }
}
