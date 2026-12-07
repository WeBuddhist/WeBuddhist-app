import 'package:flutter/material.dart';
import 'package:flutter_pecha/core/extensions/context_ext.dart';
import 'package:flutter_pecha/core/theme/app_colors.dart';
import 'package:flutter_pecha/features/calendar/presentation/calendar_colors.dart';
import 'package:flutter_pecha/features/calendar/presentation/calendar_l10n_utils.dart';
import 'package:flutter_pecha/features/calendar/presentation/providers/tibetan_calendar_providers.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

/// "Thu 19 Nov" and a Today pill, disabled while today is selected and its
/// month is in the grid. Browsing to another month enables it again.
class CalendarDateRow extends ConsumerWidget {
  const CalendarDateRow({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final colors = CalendarColors.of(context);
    final dark = theme.brightness == Brightness.dark;
    final day = ref.watch(selectedCalendarDayProvider);
    final focusedMonth = ref.watch(focusedCalendarMonthProvider);
    final today = dateOnly(DateTime.now());
    final isToday =
        day == today && focusedMonth == DateTime(today.year, today.month, 1);

    return Row(
      children: [
        Expanded(
          child: Text(
            DateFormat('EEE d MMM', dateFormatLocale(context)).format(day),
            style: theme.textTheme.titleMedium?.copyWith(
              fontSize: 16,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
        SizedBox(
          height: 32,
          child: FilledButton(
            onPressed: isToday ? null : () => showCalendarToday(ref),
            style: FilledButton.styleFrom(
              backgroundColor:
                  dark ? AppColors.surfaceWhite : AppColors.textPrimary,
              foregroundColor:
                  dark ? AppColors.textPrimary : AppColors.surfaceWhite,
              disabledBackgroundColor: colors.disabledFill,
              disabledForegroundColor: colors.disabledText,
              padding: const EdgeInsets.symmetric(horizontal: 14),
              shape: const StadiumBorder(),
              textStyle: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w600,
              ),
            ),
            child: Text(context.l10n.calendar_today),
          ),
        ),
      ],
    );
  }
}
