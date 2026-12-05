import 'package:flutter/material.dart';
import 'package:flutter_pecha/core/extensions/context_ext.dart';
import 'package:flutter_pecha/features/calendar/domain/models/calendar_event.dart';
import 'package:flutter_pecha/features/calendar/presentation/calendar_l10n_utils.dart';
import 'package:flutter_pecha/features/group_profile/presentation/widgets/group_event_sheet.dart';
import 'package:intl/intl.dart';

/// A calendar item's description: "Thu 19 Nov · Day 10 · Dzongsar Shedra",
/// then the text.
class CalendarItemDetailSheet extends StatelessWidget {
  const CalendarItemDetailSheet({super.key, required this.event});

  final CalendarEvent event;

  static Future<void> show(BuildContext context, CalendarEvent event) =>
      GroupEventSheet.show<void>(
        context,
        builder: (_) => CalendarItemDetailSheet(event: event),
      );

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l10n = context.l10n;
    final lunarDay = event.lunarDay;
    final meta = [
      DateFormat('EEE d MMM', dateFormatLocale(context)).format(event.date),
      if (lunarDay != null) lunarDayLabel(l10n, lunarDay),
      if (eventSourceName(l10n, event) case final source?) source,
    ].join(' · ');

    return GroupEventSheet(
      title: eventTitle(l10n, event),
      maxHeightFactor: 0.7,
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(24, 16, 24, 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              meta,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.onSurface.withValues(alpha: 0.6),
              ),
            ),
            const SizedBox(height: 8),
            Text(
              event.description ?? '',
              strutStyle: context.tibetanStrutStyle(14),
              style: theme.textTheme.bodyMedium,
            ),
          ],
        ),
      ),
    );
  }
}
