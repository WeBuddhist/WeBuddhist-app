import 'package:flutter/material.dart';
import 'package:flutter_pecha/core/constants/app_assets.dart';
import 'package:flutter_pecha/core/extensions/context_ext.dart';
import 'package:flutter_pecha/features/calendar/presentation/calendar_l10n_utils.dart';
import 'package:flutter_pecha/features/calendar/presentation/providers/calendar_type_providers.dart';
import 'package:flutter_pecha/features/group_profile/presentation/widgets/group_event_sheet.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

/// What the ⋮ menu picked; the screen opens it once the menu has closed.
enum CalendarSettingsAction { addEvent, calendars, birthday }

/// "Calendar settings": Add event, Calendars and, with a Vajrayana calendar,
/// Birthday with the saved date.
class CalendarSettingsSheet extends ConsumerWidget {
  const CalendarSettingsSheet({super.key});

  static Future<CalendarSettingsAction?> show(BuildContext context) =>
      GroupEventSheet.show<CalendarSettingsAction>(
        context,
        builder: (_) => const CalendarSettingsSheet(),
      );

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final birthday = ref.watch(birthdayProvider).date;
    final showsBirthday = ref.watch(showsAstrologyProvider);
    void pick(CalendarSettingsAction action) =>
        Navigator.of(context).pop(action);

    return GroupEventSheet(
      title: l10n.calendar_settings_title,
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            _MenuRow(
              icon: AppAssets.plus,
              label: l10n.calendar_add_event,
              showsArrow: false,
              onTap: () => pick(CalendarSettingsAction.addEvent),
            ),
            _MenuRow(
              icon: AppAssets.calendarDots,
              label: l10n.calendar_menu_calendars,
              onTap: () => pick(CalendarSettingsAction.calendars),
            ),
            if (showsBirthday)
              _MenuRow(
                icon: AppAssets.cake,
                label: l10n.calendar_menu_birthday,
                value:
                    birthday == null
                        ? null
                        : DateFormat(
                          'd MMM y',
                          dateFormatLocale(context),
                        ).format(birthday),
                onTap: () => pick(CalendarSettingsAction.birthday),
              ),
            const SizedBox(height: 16),
          ],
        ),
      ),
    );
  }
}

class _MenuRow extends StatelessWidget {
  const _MenuRow({
    required this.icon,
    required this.label,
    required this.onTap,
    this.value,
    this.showsArrow = true,
  });

  final IconData icon;
  final String label;
  final String? value;
  final bool showsArrow;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final muted = theme.colorScheme.onSurface.withValues(alpha: 0.6);
    return InkWell(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
        decoration: BoxDecoration(
          border: Border(
            bottom: BorderSide(
              color: theme.dividerColor.withValues(alpha: 0.4),
            ),
          ),
        ),
        child: Row(
          children: [
            Icon(icon, size: 22, color: theme.colorScheme.onSurface),
            const SizedBox(width: 14),
            Expanded(
              child: Text(
                label,
                style: theme.textTheme.bodyLarge?.copyWith(fontSize: 16),
              ),
            ),
            if (value != null) ...[
              Text(
                value!,
                style: theme.textTheme.bodyMedium?.copyWith(color: muted),
              ),
              const SizedBox(width: 8),
            ],
            if (showsArrow)
              Icon(
                AppAssets.caretRight,
                size: 20,
                color: theme.colorScheme.onSurface,
              ),
          ],
        ),
      ),
    );
  }
}
