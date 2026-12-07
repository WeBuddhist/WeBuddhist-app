import 'package:flutter/material.dart';
import 'package:flutter_pecha/core/constants/app_assets.dart';
import 'package:flutter_pecha/core/extensions/context_ext.dart';
import 'package:flutter_pecha/core/theme/app_colors.dart';
import 'package:flutter_pecha/features/calendar/presentation/widgets/choose_calendar_sheet.dart';

/// Settings row "Calendar ›" that opens "Choose calendars". It shows no
/// value: a viewer may have several calendars.
class CalendarTypeSettingsRow extends StatelessWidget {
  const CalendarTypeSettingsRow({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l10n = context.l10n;

    return InkWell(
      onTap: () => ChooseCalendarSheet.show(context),
      borderRadius: BorderRadius.circular(8),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 12),
        child: Row(
          children: [
            Icon(
              AppAssets.calendarBlank,
              size: 24,
              color: theme.iconTheme.color,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                l10n.settings_calendar_row,
                style: theme.textTheme.bodyLarge,
              ),
            ),
            const SizedBox(width: 4),
            Icon(AppAssets.caretRight, size: 24, color: AppColors.grey600),
          ],
        ),
      ),
    );
  }
}
