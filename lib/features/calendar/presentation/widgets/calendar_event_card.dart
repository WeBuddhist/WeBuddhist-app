import 'package:flutter/material.dart';
import 'package:flutter_pecha/core/core.dart';
import 'package:flutter_pecha/core/extensions/context_ext.dart';
import 'package:flutter_pecha/core/widgets/cached_network_image_widget.dart';
import 'package:flutter_pecha/features/calendar/domain/models/calendar_event.dart';
import 'package:flutter_pecha/features/calendar/presentation/calendar_colors.dart';
import 'package:flutter_pecha/features/calendar/presentation/calendar_l10n_utils.dart';
import 'package:flutter_pecha/features/calendar/presentation/providers/calendar_event_sources_providers.dart';
import 'package:flutter_pecha/features/calendar/presentation/widgets/calendar_item_detail_sheet.dart';
import 'package:flutter_pecha/features/calendar/presentation/widgets/personal_event_sheet.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

/// One item of the selected day: where it came from, its title and when it
/// happens; space and personal events also show their date. Space events open
/// their page, personal events their edit sheet, and calendar items their
/// description; a calendar item without one takes no taps and shows no arrow.
class CalendarEventCard extends ConsumerStatefulWidget {
  const CalendarEventCard({super.key, required this.event});

  final CalendarEvent event;

  @override
  ConsumerState<CalendarEventCard> createState() => _CalendarEventCardState();
}

class _CalendarEventCardState extends ConsumerState<CalendarEventCard> {
  /// True while a personal event's details load, before its sheet can open.
  bool _opening = false;

  Future<void> _open() async {
    final event = widget.event;
    if (_opening) return;
    if (event.kind == CalendarEventKind.calendar) {
      CalendarItemDetailSheet.show(context, event);
      return;
    }
    final id = event.eventId;
    if (id == null) return;
    if (event.kind == CalendarEventKind.group) {
      context.push(AppRoutes.groupEventPath(id, source: 'calendar'));
      return;
    }

    final messenger = ScaffoldMessenger.of(context);
    final l10n = context.l10n;
    setState(() => _opening = true);
    // The feed row lacks the first date, which the repeat options come from.
    final result = await ref
        .read(personalCalendarRepositoryProvider)
        .getEvent(id);
    if (!mounted) return;
    setState(() => _opening = false);
    final personalEvent = result.fold((_) => null, (value) => value);
    if (personalEvent == null) {
      messenger.showSnackBar(
        SnackBar(content: Text(l10n.something_went_wrong)),
      );
      return;
    }
    final deleted = await PersonalEventSheet.show(
      context,
      date: event.date,
      event: personalEvent,
    );
    if (deleted == true) {
      messenger.showSnackBar(
        SnackBar(content: Text(l10n.calendar_event_deleted)),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final event = widget.event;
    final theme = Theme.of(context);
    final colors = CalendarColors.of(context);
    final muted = theme.colorScheme.onSurface.withValues(alpha: 0.6);
    final locale = dateFormatLocale(context);
    final radius = BorderRadius.circular(16);
    final showsDate = event.kind != CalendarEventKind.calendar;

    return Material(
      color: colors.card(context),
      borderRadius: radius,
      child: InkWell(
        borderRadius: radius,
        onTap: event.isTappable ? _open : null,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          child: Row(
            children: [
              if (showsDate) ...[
                _DateBlock(
                  day: '${event.date.day}',
                  weekday:
                      DateFormat.E(locale).format(event.date).toUpperCase(),
                ),
                const SizedBox(width: 12),
              ],
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _SourceRow(event: event, color: muted),
                    const SizedBox(height: 2),
                    Text(
                      eventTitle(context.l10n, event),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      strutStyle: context.tibetanStrutStyle(16),
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      event.kind == CalendarEventKind.calendar
                          ? context.l10n.group_event_all_day
                          : eventDetailLine(context, event),
                      style: theme.textTheme.bodyMedium?.copyWith(
                        fontSize: 14,
                        color: muted,
                      ),
                    ),
                  ],
                ),
              ),
              if (event.isTappable) ...[
                const SizedBox(width: 8),
                _opening
                    ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                    : Icon(
                      AppAssets.caretRight,
                      size: 20,
                      color: theme.colorScheme.onSurface,
                    ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _DateBlock extends StatelessWidget {
  const _DateBlock({required this.day, required this.weekday});

  final String day;
  final String weekday;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      width: 56,
      padding: const EdgeInsets.symmetric(vertical: 10),
      decoration: BoxDecoration(
        color: CalendarColors.of(context).warmFill,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            day,
            style: theme.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w600,
            ),
          ),
          Text(
            weekday,
            style: theme.textTheme.labelSmall?.copyWith(
              color: theme.colorScheme.onSurface.withValues(alpha: 0.6),
              letterSpacing: 0.5,
            ),
          ),
        ],
      ),
    );
  }
}

/// A tradition calendar with the calendar icon, or the space or person with
/// their avatar.
class _SourceRow extends StatelessWidget {
  const _SourceRow({required this.event, required this.color});

  final CalendarEvent event;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final name = eventSourceName(context.l10n, event);
    if (name == null || name.isEmpty) return const SizedBox.shrink();
    final isTradition = event.calendarType != null;
    final avatarUrl = isTradition ? null : event.sourceAvatarUrl;

    final Widget fallback = Icon(
      isTradition ? AppAssets.calendarDots : AppAssets.userCircle,
      size: 16,
      color: color,
    );
    return Row(
      children: [
        ClipOval(
          child: SizedBox(
            width: 16,
            height: 16,
            child:
                avatarUrl != null && avatarUrl.isNotEmpty
                    ? CachedNetworkImageWidget(
                      imageUrl: avatarUrl,
                      width: 16,
                      height: 16,
                      fit: BoxFit.cover,
                      errorWidget: fallback,
                    )
                    : fallback,
          ),
        ),
        const SizedBox(width: 6),
        Expanded(
          child: Text(
            name,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: Theme.of(
              context,
            ).textTheme.bodySmall?.copyWith(fontSize: 12, color: color),
          ),
        ),
      ],
    );
  }
}
