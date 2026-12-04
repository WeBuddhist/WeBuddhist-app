import 'package:flutter/material.dart';
import 'package:flutter_pecha/core/extensions/context_ext.dart';
import 'package:flutter_pecha/features/calendar/presentation/calendar_l10n_utils.dart';
import 'package:flutter_pecha/features/calendar/presentation/providers/tibetan_calendar_providers.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

/// Month navigation header: ‹ / › chevrons around the Gregorian month/year and
/// a Tibetan lunar-month subtitle. Drives [focusedCalendarMonthProvider].
class CalendarMonthNav extends ConsumerWidget {
  const CalendarMonthNav({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final l10n = context.l10n;
    final focusedMonth = ref.watch(focusedCalendarMonthProvider);

    final monthTitle = DateFormat.yMMMM(
      dateFormatLocale(context),
    ).format(focusedMonth);
    // The lunar months the Gregorian month spans, e.g. "9th–10th lunar month".
    final firstLunar = ref.watch(resolvedDayProvider(focusedMonth)).lunarMonth;
    final lastLunar =
        ref
            .watch(
              resolvedDayProvider(
                DateTime(focusedMonth.year, focusedMonth.month + 1, 0),
              ),
            )
            .lunarMonth;
    // Shown once the month's data is in, like the grid's lunar days.
    final ready = ref.watch(mainMonthReadyProvider(focusedMonth));
    final lunarSubtitle = lunarMonthRangeLabel(
      context,
      l10n,
      firstLunar,
      lastLunar,
    );

    void shift(int months) {
      ref.read(focusedCalendarMonthProvider.notifier).state = DateTime(
        focusedMonth.year,
        focusedMonth.month + months,
        1,
      );
    }

    return Row(
      children: [
        _NavChevron(icon: Icons.chevron_left, onTap: () => shift(-1)),
        Expanded(
          child: Column(
            children: [
              Text(
                monthTitle,
                textAlign: TextAlign.center,
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
              if (ready) ...[
                const SizedBox(height: 2),
                Text(
                  lunarSubtitle,
                  textAlign: TextAlign.center,
                  strutStyle: context.tibetanStrutStyle(
                    theme.textTheme.bodySmall?.fontSize ?? 12,
                  ),
                  style: theme.textTheme.bodySmall?.copyWith(
                    fontWeight: FontWeight.w600,
                    color: theme.colorScheme.onSurface.withValues(alpha: 0.7),
                  ),
                ),
              ],
            ],
          ),
        ),
        _NavChevron(icon: Icons.chevron_right, onTap: () => shift(1)),
      ],
    );
  }
}

class _NavChevron extends StatelessWidget {
  const _NavChevron({required this.icon, required this.onTap});

  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Material(
      color: Colors.transparent,
      shape: const CircleBorder(),
      child: InkWell(
        customBorder: const CircleBorder(),
        onTap: onTap,
        child: Container(
          width: 36,
          height: 36,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            border: Border.all(
              color: theme.colorScheme.onSurface.withValues(alpha: 0.15),
            ),
          ),
          child: Icon(icon, size: 20, color: theme.colorScheme.onSurface),
        ),
      ),
    );
  }
}
