import 'package:flutter/material.dart';
import 'package:flutter_pecha/core/constants/app_assets.dart';
import 'package:flutter_pecha/core/extensions/context_ext.dart';
import 'package:flutter_pecha/core/theme/app_colors.dart';
import 'package:flutter_pecha/core/utils/tibetan_numerals.dart';
import 'package:flutter_pecha/features/mala/domain/entities/mala_skin.dart';
import 'package:flutter_pecha/features/mala/presentation/widgets/mala_bead_tile.dart';
import 'package:flutter_pecha/features/mala/presentation/widgets/mala_beads.dart';

/// What the Request sent sheet shows of the mala that was just requested.
typedef SpaceMalaRequestSent = ({
  String name,
  int beadsPerRound,

  /// The bead it will have: the picked skin, or the backend's default.
  MalaSkin? skin,
});

/// Confirms a mala request went to the WeBuddhist team (Figma R6), with the
/// requested mala as a card marked In review.
class SpaceMalaRequestSentSheet extends StatelessWidget {
  const SpaceMalaRequestSentSheet({super.key, required this.sent});

  final SpaceMalaRequestSent sent;

  static Future<void> show(BuildContext context, SpaceMalaRequestSent sent) {
    return showModalBottomSheet<void>(
      context: context,
      useRootNavigator: true,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      barrierColor: Colors.black.withValues(alpha: 0.5),
      builder: (_) => SpaceMalaRequestSentSheet(sent: sent),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final ink = isDark ? AppColors.textPrimaryDark : AppColors.textPrimary;
    final muted = isDark ? AppColors.textTertiaryDark : AppColors.textSecondary;
    final tint = isDark ? AppColors.surfaceVariantDark : AppColors.grey100;
    final skin = sent.skin;
    final beads =
        context.isTibetanLocale
            ? toTibetanDigits(sent.beadsPerRound)
            : '${sent.beadsPerRound}';

    return Container(
      decoration: BoxDecoration(
        color: isDark ? AppColors.cardDark : AppColors.surfaceWhite,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
      ),
      child: SafeArea(
        top: false,
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Align(
                alignment: AlignmentDirectional.centerEnd,
                child: IconButton(
                  tooltip: MaterialLocalizations.of(context).closeButtonTooltip,
                  icon: Icon(AppAssets.x, color: ink),
                  onPressed: () => Navigator.of(context).pop(),
                ),
              ),
              Center(
                child: Container(
                  width: 80,
                  height: 80,
                  decoration: BoxDecoration(color: tint, shape: BoxShape.circle),
                  child: Icon(AppAssets.check, size: 32, color: ink),
                ),
              ),
              const SizedBox(height: 20),
              Text(
                l10n.space_mala_request_sent_title,
                textAlign: TextAlign.center,
                strutStyle: context.tibetanStrutStyle(24, compact: true),
                style: TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.w700,
                  color: ink,
                ),
              ),
              const SizedBox(height: 12),
              Text(
                l10n.space_mala_request_sent_body,
                textAlign: TextAlign.center,
                strutStyle: context.tibetanStrutStyle(15),
                style: TextStyle(fontSize: 15, height: 1.45, color: muted),
              ),
              const SizedBox(height: 24),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 14,
                ),
                decoration: BoxDecoration(
                  color:
                      isDark
                          ? AppColors.surfaceVariantDark
                          : AppColors.surfaceWhite,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color:
                        isDark ? AppColors.cardBorderDark : AppColors.grey300,
                  ),
                ),
                child: Row(
                  children: [
                    if (skin == null)
                      const MalaBeadPreview(size: 40)
                    else
                      MalaSkinPreview(skin: skin, size: 40),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            sent.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            strutStyle: context.tibetanStrutStyle(16),
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w600,
                              color: ink,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            l10n.space_mala_beads_sent_now(beads),
                            // Wraps rather than cutting "Sent just now" at
                            // large text sizes or in longer languages.
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            strutStyle: context.tibetanStrutStyle(13),
                            style: TextStyle(fontSize: 13, color: muted),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 12),
                    _InReviewBadge(color: tint, textColor: muted),
                  ],
                ),
              ),
              const SizedBox(height: 24),
              FilledButton(
                onPressed: () => Navigator.of(context).pop(),
                style: FilledButton.styleFrom(
                  minimumSize: const Size.fromHeight(48),
                  shape: const StadiumBorder(),
                  backgroundColor:
                      isDark ? AppColors.surfaceWhite : AppColors.textPrimary,
                  foregroundColor:
                      isDark ? AppColors.textPrimary : AppColors.surfaceWhite,
                ),
                child: Text(
                  l10n.space_mala_back_to_space,
                  strutStyle: context.tibetanStrutStyle(16),
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// "In review": the WeBuddhist team has the request and has not added the
/// mala yet.
class _InReviewBadge extends StatelessWidget {
  const _InReviewBadge({required this.color, required this.textColor});

  final Color color;
  final Color textColor;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(
        context.l10n.space_mala_in_review,
        strutStyle: context.tibetanStrutStyle(12),
        style: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w500,
          color: textColor,
        ),
      ),
    );
  }
}
