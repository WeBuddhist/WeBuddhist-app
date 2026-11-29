import 'package:flutter/material.dart';
import 'package:flutter_pecha/core/extensions/context_ext.dart';
import 'package:flutter_pecha/core/l10n/intl_format_locale.dart';
import 'package:flutter_pecha/core/theme/app_colors.dart';
import 'package:intl/intl.dart';

/// "This event has ended", with [endDate]'s day on the right when known.
/// Shown on a finished group event and on a finished group accumulation,
/// styled like the event page's organizer card.
class EventEndedCard extends StatelessWidget {
  final DateTime? endDate;
  final bool isDark;

  const EventEndedCard({
    super.key,
    required this.endDate,
    required this.isDark,
  });

  @override
  Widget build(BuildContext context) {
    final lastDay = endDate?.toLocal();
    final dateText = lastDay == null
        ? null
        : DateFormat('d MMM y', intlFormatLocaleOf(context)).format(lastDay);
    final cardColor = isDark
        ? AppColors.cardBackgroundDark
        : AppColors.surfaceWhite;
    final dateColor = isDark
        ? AppColors.textTertiaryDark
        : AppColors.textSecondary;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
      decoration: BoxDecoration(
        color: cardColor,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: [
          Expanded(
            child: Text(
              context.l10n.connect_event_has_ended,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
            ),
          ),
          if (dateText != null) ...[
            const SizedBox(width: 12),
            Text(
              dateText,
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w500,
                color: dateColor,
              ),
            ),
          ],
        ],
      ),
    );
  }
}
