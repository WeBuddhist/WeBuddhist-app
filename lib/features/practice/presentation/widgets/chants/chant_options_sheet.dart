import 'package:flutter/material.dart';
import 'package:flutter_pecha/core/constants/app_assets.dart';
import 'package:flutter_pecha/core/extensions/context_ext.dart';
import 'package:flutter_pecha/core/theme/app_colors.dart';
import 'package:flutter_pecha/features/practice/presentation/widgets/chants/chant_book_colors.dart';
import 'package:flutter_pecha/features/practice/presentation/widgets/chants/chant_text.dart';

/// Shows a [ChantOptionsSheet] titled [title]; resolves to what a row's
/// `onTap` popped, or null when closed.
Future<T?> showChantOptionsSheet<T>(
  BuildContext context, {
  required String title,
  required List<ChantSheetOption> Function(BuildContext sheetContext) options,
}) {
  final isDark = Theme.of(context).brightness == Brightness.dark;
  return showModalBottomSheet<T>(
    context: context,
    useRootNavigator: true,
    backgroundColor: Colors.transparent,
    builder:
        (sheetContext) => ChantOptionsSheet(
          title: title,
          isDark: isDark,
          options: options(sheetContext),
        ),
  );
}

/// One row of [ChantOptionsSheet]: a label, maybe a line under it, red
/// when [destructive], with a radio mark when [selected] is set.
class ChantSheetOption {
  const ChantSheetOption({
    required this.label,
    required this.onTap,
    this.subtitle,
    this.destructive = false,
    this.selected,
  });

  final String label;
  final VoidCallback onTap;
  final String? subtitle;
  final bool destructive;
  final bool? selected;
}

/// A sheet titled with a chant or book, with a close button, then rows.
class ChantOptionsSheet extends StatelessWidget {
  const ChantOptionsSheet({
    super.key,
    required this.title,
    required this.isDark,
    required this.options,
  });

  final String title;
  final bool isDark;
  final List<ChantSheetOption> options;

  @override
  Widget build(BuildContext context) {
    final titleColor =
        isDark ? AppColors.textPrimaryDark : AppColors.textPrimary;
    final divider = isDark ? AppColors.grey800 : AppColors.grey300;
    return ClipRRect(
      borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
      child: ColoredBox(
        color: ChantBookColors.sheet(isDark),
        child: SafeArea(
          top: false,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              ColoredBox(
                color: ChantBookColors.tint(isDark),
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(20, 8, 8, 4),
                  child: Row(
                    children: [
                      Expanded(
                        child: ChantContentText(
                          title,
                          style: TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.w600,
                            color: titleColor,
                          ),
                        ),
                      ),
                      IconButton(
                        tooltip: context.l10n.close,
                        icon: Icon(AppAssets.x, color: titleColor),
                        onPressed: () => Navigator.of(context).pop(),
                      ),
                    ],
                  ),
                ),
              ),
              for (final option in options)
                Semantics(
                  selected: option.selected,
                  button: true,
                  child: InkWell(
                    onTap: option.onTap,
                    child: Container(
                      constraints: const BoxConstraints(minHeight: 52),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 20,
                        vertical: 10,
                      ),
                      decoration: BoxDecoration(
                        border: Border(bottom: BorderSide(color: divider)),
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  option.label,
                                  style: TextStyle(
                                    fontSize: 15,
                                    color:
                                        option.destructive
                                            ? AppColors.error
                                            : titleColor,
                                  ),
                                ),
                                if (option.subtitle != null) ...[
                                  const SizedBox(height: 2),
                                  Text(
                                    option.subtitle!,
                                    style: TextStyle(
                                      fontSize: 13,
                                      color: ChantBookColors.secondaryText(
                                        isDark,
                                      ),
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          ),
                          if (option.selected != null)
                            Icon(
                              option.selected!
                                  ? Icons.radio_button_checked
                                  : Icons.radio_button_unchecked,
                              size: 22,
                              color:
                                  option.selected!
                                      ? titleColor
                                      : ChantBookColors.secondaryText(isDark),
                            ),
                        ],
                      ),
                    ),
                  ),
                ),
              const SizedBox(height: 16),
            ],
          ),
        ),
      ),
    );
  }
}
