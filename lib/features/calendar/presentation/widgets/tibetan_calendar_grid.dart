import 'package:flutter/material.dart';
import 'package:flutter_pecha/features/calendar/presentation/calendar_colors.dart';
import 'package:flutter_pecha/features/calendar/presentation/calendar_l10n_utils.dart';
import 'package:flutter_pecha/features/calendar/presentation/providers/tibetan_calendar_providers.dart';
import 'package:flutter_pecha/features/calendar/presentation/widgets/calendar_day_cell.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:table_calendar/table_calendar.dart';

/// The month grid. Renders each day with its Gregorian + Tibetan lunar day via
/// [CalendarDayCell], drives selection and month navigation through the
/// calendar providers, and reads resolved days from [resolvedMonthDaysProvider]
/// (backend-primary, engine fallback) so cells don't re-convert on every
/// rebuild.
class TibetanCalendarGrid extends ConsumerWidget {
  const TibetanCalendarGrid({super.key, this.onDayLongPressed});

  /// Long-pressing a day selects it, then calls this (to add an event).
  final ValueChanged<DateTime>? onDayLongPressed;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final focusedMonth = ref.watch(focusedCalendarMonthProvider);
    final selectedDay = ref.watch(selectedCalendarDayProvider);
    final lunarDays = ref.watch(resolvedMonthDaysProvider(focusedMonth));
    // Until the month's data is in (loading, or failed with nothing stored)
    // the grid shows the dates only: no lunar days and no dots.
    final ready = ref.watch(mainMonthReadyProvider(focusedMonth));

    // Dates within the focused month that have at least one item.
    final eventDays =
        ready
            ? ref.watch(monthItemsProvider(focusedMonth)).keys.toSet()
            : const <DateTime>{};

    /// "10"; "M10 1" on the 1st and where a lunar month starts; "3ʹ" when the
    /// lunar day repeats the day before's.
    String? lunarFor(DateTime date) {
      if (!ready) return null;
      final key = dateOnly(date);
      final day = lunarDays[key];
      if (day == null) return null;
      final previous = lunarDays[previousDay(key)];
      if (isRepeatedLunarDay(previous, day)) return '${day.lunarDay}ʹ';
      final startsMonth =
          (key.day == 1 && key.month == focusedMonth.month) ||
          (previous != null && previous.lunarMonth != day.lunarMonth);
      return startsMonth
          ? 'M${day.lunarMonth} ${day.lunarDay}'
          : '${day.lunarDay}';
    }

    bool hasEvent(DateTime day) => eventDays.contains(dateOnly(day));

    void select(DateTime selected, DateTime focused) {
      ref.read(selectedCalendarDayProvider.notifier).state = dateOnly(selected);
      final month = DateTime(focused.year, focused.month, 1);
      if (month != focusedMonth) {
        ref.read(focusedCalendarMonthProvider.notifier).state = month;
      }
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 10),
      decoration: BoxDecoration(
        color: CalendarColors.of(context).card(context),
        borderRadius: BorderRadius.circular(16),
      ),
      child: TableCalendar<void>(
        firstDay: DateTime.utc(1900, 1, 1),
        lastDay: DateTime.utc(2100, 12, 31),
        focusedDay: focusedMonth,
        currentDay: dateOnly(DateTime.now()),
        headerVisible: false,
        startingDayOfWeek: StartingDayOfWeek.monday,
        availableGestures: AvailableGestures.horizontalSwipe,
        rowHeight: 56,
        daysOfWeekHeight: 28,
        locale: dateFormatLocale(context),
        selectedDayPredicate: (day) => isSameDay(day, selectedDay),
        onDaySelected: select,
        onDayLongPressed: (selected, focused) {
          select(selected, focused);
          onDayLongPressed?.call(dateOnly(selected));
        },
        onPageChanged: (focused) {
          ref.read(focusedCalendarMonthProvider.notifier).state = DateTime(
            focused.year,
            focused.month,
            1,
          );
        },
        daysOfWeekStyle: DaysOfWeekStyle(
          weekdayStyle: theme.textTheme.labelSmall!.copyWith(
            color: theme.colorScheme.onSurface.withValues(alpha: 0.5),
            letterSpacing: 0.5,
          ),
          weekendStyle: theme.textTheme.labelSmall!.copyWith(
            color: theme.colorScheme.onSurface.withValues(alpha: 0.5),
            letterSpacing: 0.5,
          ),
        ),
        calendarBuilders: CalendarBuilders<void>(
          dowBuilder: (context, day) {
            // Uppercase short weekday name (MON, TUE, …), localized via intl.
            final label =
                DateFormat.E(
                  dateFormatLocale(context),
                ).format(day).toUpperCase();
            return Center(
              child: Text(
                label,
                style: theme.textTheme.labelSmall?.copyWith(
                  color: theme.colorScheme.onSurface.withValues(alpha: 0.5),
                  letterSpacing: 0.5,
                ),
              ),
            );
          },
          defaultBuilder:
              (context, day, focused) => CalendarDayCell(
                gregorianDay: day.day,
                lunarLabel: lunarFor(day),
                hasEvent: hasEvent(day),
              ),
          todayBuilder:
              (context, day, focused) => CalendarDayCell(
                gregorianDay: day.day,
                lunarLabel: lunarFor(day),
                isToday: true,
                hasEvent: hasEvent(day),
              ),
          selectedBuilder:
              (context, day, focused) => CalendarDayCell(
                gregorianDay: day.day,
                lunarLabel: lunarFor(day),
                isSelected: true,
                isToday: isSameDay(day, dateOnly(DateTime.now())),
                hasEvent: hasEvent(day),
              ),
          outsideBuilder:
              (context, day, focused) => CalendarDayCell(
                gregorianDay: day.day,
                lunarLabel: lunarFor(day),
                isOutside: true,
              ),
        ),
      ),
    );
  }
}
