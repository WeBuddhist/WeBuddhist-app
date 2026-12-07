import 'package:flutter/material.dart';
import 'package:flutter_pecha/core/theme/app_colors.dart';

/// One day of the grid: the Gregorian date top left, the lunar day bottom
/// right ("10", "M10 1" where a lunar month starts, "3ʹ" on a doubled day) and
/// a blue dot when the day has items. Today has an outline, also while it is
/// selected; any other selected day is a black cell.
class CalendarDayCell extends StatelessWidget {
  const CalendarDayCell({
    super.key,
    required this.gregorianDay,
    required this.lunarLabel,
    this.isOutside = false,
    this.isSelected = false,
    this.isToday = false,
    this.hasEvent = false,
  });

  final int gregorianDay;
  final String? lunarLabel;
  final bool isOutside;
  final bool isSelected;
  final bool isToday;
  final bool hasEvent;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final dark = theme.brightness == Brightness.dark;
    final onSurface = theme.colorScheme.onSurface;

    final Color fill;
    final Color dateColor;
    final Color lunarColor;
    // Today keeps its outline when selected; only another day turns black.
    if (isSelected && !isToday) {
      fill = dark ? AppColors.surfaceWhite : AppColors.textPrimary;
      dateColor = dark ? AppColors.textPrimary : AppColors.surfaceWhite;
      lunarColor = dateColor.withValues(alpha: 0.8);
    } else if (isOutside) {
      fill = Colors.transparent;
      dateColor = onSurface.withValues(alpha: 0.35);
      lunarColor = onSurface.withValues(alpha: 0.3);
    } else {
      fill = dark ? AppColors.surfaceVariantDark : AppColors.goldLight;
      dateColor = onSurface;
      lunarColor = onSurface.withValues(alpha: 0.6);
    }

    return Container(
      margin: const EdgeInsets.all(2),
      decoration: BoxDecoration(
        color: fill,
        borderRadius: BorderRadius.circular(8),
        border: isToday ? Border.all(color: onSurface, width: 1.2) : null,
      ),
      child: Stack(
        children: [
          Positioned(
            top: 4,
            left: 6,
            child: Text(
              '$gregorianDay',
              style: theme.textTheme.titleSmall?.copyWith(
                fontSize: 15,
                color: dateColor,
                fontWeight:
                    isSelected || isToday ? FontWeight.w700 : FontWeight.w500,
              ),
            ),
          ),
          if (lunarLabel != null)
            Positioned(
              right: 5,
              bottom: 4,
              left: 4,
              child: Text(
                lunarLabel!,
                maxLines: 1,
                softWrap: false,
                overflow: TextOverflow.visible,
                textAlign: TextAlign.right,
                style: theme.textTheme.labelSmall?.copyWith(
                  fontSize: 10,
                  color: lunarColor,
                  fontWeight:
                      lunarLabel!.startsWith('M')
                          ? FontWeight.w600
                          : FontWeight.w400,
                ),
              ),
            ),
          if (hasEvent)
            Positioned(
              top: 5,
              right: 5,
              child: Container(
                width: 6,
                height: 6,
                decoration: BoxDecoration(
                  color: dark ? AppColors.blueDark : AppColors.brandblue,
                  shape: BoxShape.circle,
                ),
              ),
            ),
        ],
      ),
    );
  }
}
