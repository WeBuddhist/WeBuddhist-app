import 'package:flutter/material.dart';
import 'package:flutter_pecha/core/constants/app_assets.dart';
import 'package:flutter_pecha/core/extensions/context_ext.dart';
import 'package:flutter_pecha/core/localization/app_language.dart';
import 'package:flutter_pecha/core/theme/app_colors.dart';

/// Language chips for content written in several languages: one chip per
/// [selected] code (the [active] one filled) and a trailing "+" for [onAdd].
class LanguageChips extends StatelessWidget {
  const LanguageChips({
    super.key,
    required this.languages,
    required this.selected,
    required this.active,
    required this.isDark,
    required this.onTap,
    required this.onAdd,
  });

  final List<AppLanguage> languages;
  final List<String> selected;
  final String active;
  final bool isDark;
  final ValueChanged<String>? onTap;
  final VoidCallback? onAdd;

  String _labelFor(String code) {
    return languages
            .where((language) => language.code == code)
            .firstOrNull
            ?.nativeName ??
        code;
  }

  @override
  Widget build(BuildContext context) {
    final activeBackground = isDark
        ? AppColors.surfaceWhite
        : AppColors.textPrimary;
    final activeForeground = isDark
        ? AppColors.textPrimary
        : AppColors.surfaceWhite;
    final idleBackground = isDark
        ? AppColors.surfaceVariantDark
        : AppColors.grey100;
    final idleForeground = isDark
        ? AppColors.textPrimaryDark
        : AppColors.textPrimary;

    Widget chip({
      required Widget child,
      required bool isActive,
      required VoidCallback? onPressed,
      String? tooltip,
    }) {
      final button = Material(
        color: isActive ? activeBackground : idleBackground,
        shape: const StadiumBorder(),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onPressed,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            child: DefaultTextStyle.merge(
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: isActive ? activeForeground : idleForeground,
              ),
              child: IconTheme.merge(
                data: IconThemeData(color: idleForeground, size: 16),
                child: child,
              ),
            ),
          ),
        ),
      );
      return tooltip == null
          ? button
          : Tooltip(message: tooltip, child: button);
    }

    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        for (final code in selected)
          chip(
            isActive: code == active,
            onPressed: onTap == null ? null : () => onTap!(code),
            child: Text(_labelFor(code)),
          ),
        chip(
          isActive: false,
          onPressed: onAdd,
          tooltip: context.l10n.group_event_languages_add,
          child: const Padding(
            padding: EdgeInsets.symmetric(vertical: 2),
            child: Icon(AppAssets.plus),
          ),
        ),
      ],
    );
  }
}
