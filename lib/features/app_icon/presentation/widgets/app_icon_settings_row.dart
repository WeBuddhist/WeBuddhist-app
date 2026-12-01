import 'package:flutter/material.dart';
import 'package:flutter_pecha/core/constants/app_assets.dart';
import 'package:flutter_pecha/core/extensions/context_ext.dart';
import 'package:flutter_pecha/core/theme/app_colors.dart';
import 'package:flutter_pecha/features/app_icon/presentation/providers/app_icon_providers.dart';
import 'package:flutter_pecha/features/app_icon/presentation/widgets/choose_app_icon_sheet.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Settings row "App icon   WeBuddhist ›" that opens the app icon picker.
/// Laid out like the Calendar row. Takes no space for anyone who cannot
/// choose an icon (see [appIconSettingVisibleProvider]).
class AppIconSettingsRow extends ConsumerWidget {
  const AppIconSettingsRow({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (!ref.watch(appIconSettingVisibleProvider)) {
      return const SizedBox.shrink();
    }
    final theme = Theme.of(context);
    final l10n = context.l10n;
    final selected = ref.watch(appIconProvider).selected;

    return InkWell(
      onTap: () => ChooseAppIconSheet.show(context),
      borderRadius: BorderRadius.circular(8),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 12),
        child: Row(
          children: [
            Icon(
              AppAssets.deviceMobile,
              size: 24,
              color: theme.iconTheme.color,
            ),
            const SizedBox(width: 12),
            Text(l10n.settings_app_icon_row, style: theme.textTheme.bodyLarge),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                selected.label,
                textAlign: TextAlign.end,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: AppColors.grey600,
                ),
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
