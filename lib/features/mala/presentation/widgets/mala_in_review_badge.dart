import 'package:flutter/material.dart';
import 'package:flutter_pecha/core/extensions/context_ext.dart';
import 'package:flutter_pecha/core/theme/app_colors.dart';

/// The "In review" pill on a mala request (Figma R6 card and the Practices
/// tiles): the WeBuddhist team has not answered it yet.
class MalaInReviewBadge extends StatelessWidget {
  const MalaInReviewBadge({super.key});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: isDark ? AppColors.surfaceVariantDark : AppColors.grey100,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(
        context.l10n.space_mala_in_review,
        strutStyle: context.tibetanStrutStyle(12),
        style: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w500,
          color: isDark ? AppColors.textTertiaryDark : AppColors.textSecondary,
        ),
      ),
    );
  }
}
