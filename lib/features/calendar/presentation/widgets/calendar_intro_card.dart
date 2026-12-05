import 'package:flutter/material.dart';
import 'package:flutter_pecha/core/constants/app_assets.dart';
import 'package:flutter_pecha/core/extensions/context_ext.dart';
import 'package:flutter_pecha/features/calendar/presentation/calendar_colors.dart';
import 'package:flutter_pecha/features/calendar/presentation/calendar_l10n_utils.dart';
import 'package:flutter_pecha/features/calendar/presentation/calendar_type_l10n.dart';
import 'package:flutter_pecha/features/calendar/presentation/providers/calendar_type_providers.dart';
import 'package:flutter_pecha/features/calendar/presentation/widgets/choose_calendar_sheet.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// First visit only: "Tibetan (Phugpa) calendar · Change · ✕". Goes away for
/// good once the viewer changes calendars or closes it.
class CalendarIntroCard extends ConsumerWidget {
  const CalendarIntroCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (!ref.watch(calendarIntroVisibleProvider)) {
      return const SizedBox.shrink();
    }
    final theme = Theme.of(context);
    final l10n = context.l10n;
    final selection = ref.watch(calendarSelectionProvider);
    final names = [
      for (final type in selection.calendarTypes) calendarTypeLabel(l10n, type),
      for (final space in selection.spaces) space.name,
    ];

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Container(
        padding: const EdgeInsets.fromLTRB(16, 4, 4, 4),
        decoration: BoxDecoration(
          color: CalendarColors.of(context).warmFill,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Row(
          children: [
            Icon(
              AppAssets.calendarDots,
              size: 20,
              color: theme.colorScheme.onSurface,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                l10n.calendar_intro_calendars(
                  joinNames(l10n, names),
                  names.length,
                ),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.bodyMedium?.copyWith(fontSize: 14),
              ),
            ),
            TextButton(
              onPressed: () => ChooseCalendarSheet.show(context),
              style: TextButton.styleFrom(
                foregroundColor: theme.colorScheme.onSurface,
                textStyle: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                ),
              ),
              child: Text(l10n.calendar_change),
            ),
            IconButton(
              icon: const Icon(AppAssets.x, size: 20),
              tooltip: MaterialLocalizations.of(context).closeButtonTooltip,
              onPressed:
                  () =>
                      ref.read(calendarIntroVisibleProvider.notifier).dismiss(),
            ),
          ],
        ),
      ),
    );
  }
}
