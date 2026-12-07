import 'package:flutter/material.dart';
import 'package:flutter_pecha/core/constants/app_assets.dart';
import 'package:flutter_pecha/core/extensions/context_ext.dart';
import 'package:flutter_pecha/core/theme/app_colors.dart';
import 'package:flutter_pecha/features/mala/domain/repositories/space_mantra_repository.dart';
import 'package:flutter_pecha/features/mala/presentation/providers/mala_providers.dart';
import 'package:flutter_pecha/features/mala/presentation/widgets/mala_beads.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Confirms a mala an admin just added to the space, with the mala itself
/// as a card. When its image did not upload, says so, since the mala was
/// kept without it.
class SpaceMalaAddedSheet extends ConsumerWidget {
  const SpaceMalaAddedSheet({super.key, required this.created});

  final SpaceMalaCreated created;

  static Future<void> show(BuildContext context, SpaceMalaCreated created) {
    return showModalBottomSheet<void>(
      context: context,
      useRootNavigator: true,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      barrierColor: Colors.black.withValues(alpha: 0.5),
      builder: (_) => SpaceMalaAddedSheet(created: created),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final ink = isDark ? AppColors.textPrimaryDark : AppColors.textPrimary;
    final muted = isDark ? AppColors.textTertiaryDark : AppColors.textSecondary;
    final mala = created.mala;
    final beadUrl = mala.beadImageUrl;
    final beadBytes =
        beadUrl == null
            ? null
            : ref.watch(malaBeadImageBytesProvider(beadUrl)).valueOrNull;
    final subtitle = mala.pronunciation ?? mala.text;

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
                  width: 72,
                  height: 72,
                  decoration: BoxDecoration(
                    color:
                        isDark ? AppColors.surfaceVariantDark : AppColors.grey100,
                    shape: BoxShape.circle,
                  ),
                  child: Icon(AppAssets.check, size: 30, color: ink),
                ),
              ),
              const SizedBox(height: 20),
              Text(
                l10n.space_mala_added_title,
                textAlign: TextAlign.center,
                strutStyle: context.tibetanStrutStyle(22, compact: true),
                style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.w700,
                  color: ink,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                l10n.space_mala_added_body,
                textAlign: TextAlign.center,
                strutStyle: context.tibetanStrutStyle(14),
                style: TextStyle(fontSize: 14, height: 1.4, color: muted),
              ),
              const SizedBox(height: 20),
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
                    MalaBeadPreview(size: 40, imageBytes: beadBytes),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            mala.title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            strutStyle: context.tibetanStrutStyle(16),
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w600,
                              color: ink,
                            ),
                          ),
                          if (subtitle.trim().isNotEmpty) ...[
                            const SizedBox(height: 2),
                            Text(
                              subtitle,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              strutStyle: context.tibetanStrutStyle(13),
                              style: TextStyle(fontSize: 13, color: muted),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              if (!created.imageSaved) ...[
                const SizedBox(height: 12),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(AppAssets.image, size: 18, color: muted),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        l10n.space_mala_image_failed,
                        strutStyle: context.tibetanStrutStyle(13),
                        style: TextStyle(fontSize: 13, color: muted),
                      ),
                    ),
                  ],
                ),
              ],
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
