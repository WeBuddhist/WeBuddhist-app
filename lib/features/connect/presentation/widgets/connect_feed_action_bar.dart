import 'package:flutter/material.dart';
import 'package:flutter_pecha/core/theme/app_colors.dart';

/// A null or 0 [count] is not drawn. [onCountTap] gives the count its own tap
/// target beside the icon.
typedef ConnectFeedAction =
    ({
      IconData icon,
      Color? iconColor,
      int? count,
      VoidCallback? onTap,
      VoidCallback? onCountTap,
    });

/// Shared engagement row for Connect feed cards.
class ConnectFeedActionBar extends StatelessWidget {
  const ConnectFeedActionBar({super.key, required this.actions, this.trailing});

  final List<ConnectFeedAction> actions;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final defaultColor =
        isDark ? AppColors.textSecondaryDark : AppColors.textSecondary;

    return Padding(
      padding: const EdgeInsets.fromLTRB(8, 4, 12, 10),
      child: Row(
        children: [
          for (var i = 0; i < actions.length; i++) ...[
            if (i > 0) const SizedBox(width: 4),
            _ActionChip(action: actions[i], defaultColor: defaultColor),
          ],
          if (trailing != null) ...[const Spacer(), trailing!],
        ],
      ),
    );
  }
}

class _ActionChip extends StatelessWidget {
  const _ActionChip({required this.action, required this.defaultColor});

  final ConnectFeedAction action;
  final Color defaultColor;

  @override
  Widget build(BuildContext context) {
    final count = action.count;
    final radius = BorderRadius.circular(20);
    final icon = Icon(
      action.icon,
      size: 22,
      color: action.iconColor ?? defaultColor,
    );
    final label =
        (count ?? 0) <= 0
            ? null
            : Transform.translate(
              offset: const Offset(0, 1),
              child: Text(
                '$count',
                style: TextStyle(
                  color: defaultColor,
                  fontSize: 14,
                  fontWeight: FontWeight.w500,
                  height: 1,
                  leadingDistribution: TextLeadingDistribution.even,
                ),
              ),
            );

    if (label != null && action.onCountTap != null) {
      return Material(
        color: Colors.transparent,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            InkWell(
              onTap: action.onTap,
              borderRadius: radius,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(8, 6, 2, 6),
                child: icon,
              ),
            ),
            InkWell(
              onTap: action.onCountTap,
              borderRadius: radius,
              child: Container(
                height: 34,
                padding: const EdgeInsets.fromLTRB(4, 0, 8, 0),
                child: Center(widthFactor: 1, child: label),
              ),
            ),
          ],
        ),
      );
    }

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: action.onTap,
        borderRadius: radius,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              icon,
              if (label != null) ...[const SizedBox(width: 6), label],
            ],
          ),
        ),
      ),
    );
  }
}
