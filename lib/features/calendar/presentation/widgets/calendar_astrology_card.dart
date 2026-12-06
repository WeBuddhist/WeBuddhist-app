import 'package:flutter/material.dart';
import 'package:flutter_pecha/core/core.dart';
import 'package:flutter_pecha/core/extensions/context_ext.dart';
import 'package:flutter_pecha/features/calendar/domain/models/moon_phase.dart';
import 'package:flutter_pecha/features/calendar/presentation/calendar_colors.dart';
import 'package:flutter_pecha/features/calendar/presentation/calendar_l10n_utils.dart';
import 'package:flutter_pecha/features/calendar/presentation/providers/tibetan_calendar_providers.dart';
import 'package:flutter_pecha/features/calendar/presentation/widgets/moon_phase_icon.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

/// The astrology card, for viewers with a Vajrayana calendar: moon phase,
/// "Today's astrology" (or "Astrology" on other days) and
/// "Day 10 · 10th lunar month · 2153" in the viewer's Tibetan calendar
/// (see [astrologyLunarDayProvider]). Opens the Astrology page.
class CalendarAstrologyCard extends ConsumerWidget {
  const CalendarAstrologyCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final l10n = context.l10n;
    final selected = ref.watch(selectedCalendarDayProvider);
    final day = ref.watch(astrologyLunarDayProvider(selected));
    final repeated = ref.watch(isRepeatedAstrologyLunarDayProvider(selected));
    final isToday = selected == dateOnly(DateTime.now());
    final radius = BorderRadius.circular(16);

    return Material(
      color: CalendarColors.of(context).card(context),
      borderRadius: radius,
      child: InkWell(
        borderRadius: radius,
        onTap: () => context.push(AppRoutes.calendarAstrologyPath(selected)),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          child: Row(
            children: [
              MoonPhaseIcon(
                phase: moonPhaseForLunarDay(day.lunarDay),
                size: 40,
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      isToday
                          ? l10n.calendar_todays_astrology
                          : l10n.calendar_astrology,
                      strutStyle: context.tibetanStrutStyle(16),
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      lunarDateLine(
                        context,
                        l10n,
                        day: day.lunarDay,
                        month: day.lunarMonth,
                        year: day.tibetanYear,
                        repeated: repeated,
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      strutStyle: context.tibetanStrutStyle(14),
                      style: theme.textTheme.bodyMedium?.copyWith(
                        fontSize: 14,
                        color: theme.colorScheme.onSurface.withValues(
                          alpha: 0.7,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Icon(
                AppAssets.caretRight,
                size: 20,
                color: theme.colorScheme.onSurface,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
