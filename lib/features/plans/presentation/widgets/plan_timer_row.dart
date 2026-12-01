import 'package:flutter/material.dart';
import 'package:flutter_pecha/core/constants/app_assets.dart';
import 'package:flutter_pecha/core/extensions/context_ext.dart';
import 'package:flutter_pecha/core/l10n/generated/app_localizations.dart';
import 'package:flutter_pecha/core/theme/app_colors.dart';
import 'package:flutter_pecha/core/utils/tibetan_numerals.dart';
import 'package:flutter_pecha/features/timer/domain/entities/preset_timer.dart';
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

/// Opens the timer screen for a plan's TIMER subtask. True when the timer ran
/// its full length (not saved early, discarded or cancelled).
Future<bool> openPlanTimer(
  BuildContext context, {
  required String name,
  required int durationMs,
}) async {
  final ranToEnd = await context.push<bool>(
    '/home/timers/active',
    extra: planSubtaskTimer(name: name, durationMs: durationMs),
  );
  return ranToEnd == true;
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
