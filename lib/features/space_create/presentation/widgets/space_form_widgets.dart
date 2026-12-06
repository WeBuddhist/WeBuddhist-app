import 'package:flutter/material.dart';
import 'package:flutter_pecha/core/constants/app_assets.dart';
import 'package:flutter_pecha/core/theme/app_colors.dart';

/// Colours of the "Create a Group" flow in the WeBuddhist App Figma file.
/// Light mode uses the file's tokens; dark mode maps them onto the app's
/// dark surfaces.
class SpaceFormColors {
  const SpaceFormColors._({
    required this.surface,
    required this.container,
    required this.stroke,
    required this.focusStroke,
    required this.textPrimary,
    required this.textSecondary,
    required this.primaryFill,
    required this.onPrimary,
    required this.pillText,
    required this.selectedOption,
    required this.sheetHeader,
    required this.sheetFooter,
    required this.handle,
  });

  final Color surface;
  final Color container;
  final Color stroke;
  final Color focusStroke;
  final Color textPrimary;
  final Color textSecondary;
  final Color primaryFill;
  final Color onPrimary;
  final Color pillText;
  final Color selectedOption;
  final Color sheetHeader;
  final Color sheetFooter;
  final Color handle;

  /// Bg color/Surface light.
  static const _surfaceLight = Color(0xFFFFF8ED);

  /// Buttons/Primary Button-fill.
  static const _primaryLight = Color(0xFF4D183B);

  static const _light = SpaceFormColors._(
    surface: _surfaceLight,
    container: AppColors.surfaceWhite,
    stroke: Color(0xFFD3D3D3),
    focusStroke: Color(0xFF090909),
    textPrimary: Color(0xFF1B1B1B),
    textSecondary: Color(0xFF4E4E4E),
    primaryFill: _primaryLight,
    onPrimary: AppColors.surfaceWhite,
    pillText: _primaryLight,
    selectedOption: _surfaceLight,
    sheetHeader: Color(0xFFFFF1DA),
    sheetFooter: Color(0xFFFBF9F4),
    handle: Color(0xFFD9D9D9),
  );

  static const _dark = SpaceFormColors._(
    surface: AppColors.backgroundDark,
    container: AppColors.surfaceDark,
    stroke: AppColors.cardBorderDark,
    focusStroke: AppColors.textPrimaryDark,
    textPrimary: AppColors.textPrimaryDark,
    textSecondary: AppColors.textTertiaryDark,
    primaryFill: AppColors.surfaceWhite,
    onPrimary: AppColors.textPrimary,
    pillText: AppColors.textPrimaryDark,
    selectedOption: AppColors.chipBackgroundDark,
    sheetHeader: AppColors.surfaceVariantDark,
    sheetFooter: AppColors.surfaceVariantDark,
    handle: AppColors.grey800,
  );

  static SpaceFormColors of(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark ? _dark : _light;
}

/// Figma "Pill button", Outline: 32 tall, used for "Change logo".
class SpacePillButton extends StatelessWidget {
  const SpacePillButton({super.key, required this.label, this.onPressed});

  final String label;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final colors = SpaceFormColors.of(context);
    return Material(
      color: Colors.transparent,
      shape: StadiumBorder(side: BorderSide(color: colors.stroke)),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onPressed,
        child: SizedBox(
          height: 32,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14),
            child: Center(
              widthFactor: 1,
              child: Text(
                label,
                style: TextStyle(
                  fontSize: 12,
                  height: 16 / 12,
                  fontWeight: FontWeight.w600,
                  color: colors.pillText,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Figma "Button", Primary: 48 tall, full radius.
class SpacePrimaryButton extends StatelessWidget {
  const SpacePrimaryButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.loading = false,
  });

  final String label;
  final VoidCallback? onPressed;
  final bool loading;

  @override
  Widget build(BuildContext context) {
    final colors = SpaceFormColors.of(context);
    final enabled = onPressed != null && !loading;
    return SizedBox(
      height: 48,
      width: double.infinity,
      child: Material(
        color:
            enabled
                ? colors.primaryFill
                : colors.primaryFill.withValues(alpha: 0.4),
        shape: const StadiumBorder(),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: enabled ? onPressed : null,
          child: Center(
            child:
                loading
                    ? SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: colors.onPrimary,
                      ),
                    )
                    : Text(
                      label,
                      style: TextStyle(
                        fontSize: 16,
                        height: 20 / 16,
                        fontWeight: FontWeight.w600,
                        color: colors.onPrimary,
                      ),
                    ),
          ),
        ),
      ),
    );
  }
}

/// A field label: 14 medium, with an optional grey suffix such as
/// "(Optional)" or a red required star.
class SpaceFieldLabel extends StatelessWidget {
  const SpaceFieldLabel(
    this.text, {
    super.key,
    this.optionalSuffix,
    this.required = false,
    this.fontWeight = FontWeight.w500,
  });

  final String text;
  final String? optionalSuffix;
  final bool required;
  final FontWeight fontWeight;

  @override
  Widget build(BuildContext context) {
    final colors = SpaceFormColors.of(context);
    final suffix = optionalSuffix;
    return Text.rich(
      TextSpan(
        children: [
          TextSpan(
            text: text,
            style: TextStyle(color: colors.textPrimary, fontWeight: fontWeight),
          ),
          if (suffix != null)
            TextSpan(
              text: ' $suffix',
              style: TextStyle(
                fontSize: 12,
                height: 16 / 12,
                color: colors.textSecondary,
                fontWeight: FontWeight.w400,
              ),
            ),
          if (required)
            const TextSpan(
              text: ' *',
              style: TextStyle(color: AppColors.error),
            ),
        ],
      ),
      style: const TextStyle(fontSize: 14, height: 18 / 14),
    );
  }
}

/// Figma "Input" border: 1px stroke, 1.5 primary on focus, radius 12.
InputDecoration spaceInputDecoration(
  BuildContext context, {
  String? hint,
  String? errorText,
  EdgeInsetsGeometry? contentPadding,
}) {
  final colors = SpaceFormColors.of(context);
  OutlineInputBorder border(Color color, [double width = 1]) =>
      OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: color, width: width),
      );
  return InputDecoration(
    hintText: hint,
    hintStyle: TextStyle(
      fontSize: 16,
      height: 20 / 16,
      color: colors.textSecondary,
    ),
    errorText: errorText,
    filled: true,
    fillColor: colors.container,
    isDense: true,
    contentPadding:
        contentPadding ??
        const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
    enabledBorder: border(colors.stroke),
    disabledBorder: border(colors.stroke),
    focusedBorder: border(colors.primaryFill, 1.5),
    errorBorder: border(AppColors.error),
    focusedErrorBorder: border(AppColors.error, 1.5),
  );
}

class SpaceSelectOption<T> {
  const SpaceSelectOption({required this.value, required this.label});

  final T value;
  final String label;
}

/// Figma "Select": a 52 tall field that opens its menu in place, below it.
class SpaceSelectField<T> extends StatefulWidget {
  const SpaceSelectField({
    super.key,
    required this.value,
    required this.options,
    required this.onChanged,
    this.enabled = true,
    this.hint,
    this.errorText,
  });

  final T value;
  final List<SpaceSelectOption<T>> options;
  final ValueChanged<T> onChanged;
  final bool enabled;

  /// Shown in place of a label while no option is selected.
  final String? hint;

  /// Shown under the field, which takes the error color.
  final String? errorText;

  @override
  State<SpaceSelectField<T>> createState() => _SpaceSelectFieldState<T>();
}

class _SpaceSelectFieldState<T> extends State<SpaceSelectField<T>> {
  bool _open = false;

  @override
  Widget build(BuildContext context) {
    final colors = SpaceFormColors.of(context);
    final selected =
        widget.options.where((o) => o.value == widget.value).firstOrNull;
    final open = _open && widget.enabled;
    final errorColor = Theme.of(context).colorScheme.error;
    final errorText = widget.errorText;
    final borderColor =
        open
            ? colors.focusStroke
            : errorText != null
            ? errorColor
            : colors.stroke;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Material(
          color: colors.container,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
            side: BorderSide(color: borderColor),
          ),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: widget.enabled ? () => setState(() => _open = !_open) : null,
            child: SizedBox(
              height: 52,
              child: Padding(
                padding: const EdgeInsets.only(left: 16, right: 12),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        selected?.label ?? widget.hint ?? '',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 16,
                          height: 20 / 16,
                          color:
                              selected == null
                                  ? colors.textSecondary
                                  : colors.textPrimary,
                        ),
                      ),
                    ),
                    Icon(
                      open ? AppAssets.caretUp : AppAssets.caretDown,
                      size: 20,
                      color: colors.textPrimary,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
        AnimatedSize(
          duration: const Duration(milliseconds: 180),
          curve: Curves.easeOutCubic,
          alignment: Alignment.topCenter,
          child:
              open
                  ? Padding(
                    padding: const EdgeInsets.only(top: 6),
                    child: _SelectMenu<T>(
                      options: widget.options,
                      value: widget.value,
                      onSelected: (value) {
                        setState(() => _open = false);
                        widget.onChanged(value);
                      },
                    ),
                  )
                  : const SizedBox(width: double.infinity),
        ),
        if (errorText != null && !open)
          Padding(
            padding: const EdgeInsets.only(left: 12, top: 6),
            child: Text(
              errorText,
              style: TextStyle(fontSize: 12, color: errorColor),
            ),
          ),
      ],
    );
  }
}

class _SelectMenu<T> extends StatelessWidget {
  const _SelectMenu({
    required this.options,
    required this.value,
    required this.onSelected,
  });

  final List<SpaceSelectOption<T>> options;
  final T value;
  final ValueChanged<T> onSelected;

  @override
  Widget build(BuildContext context) {
    final colors = SpaceFormColors.of(context);
    return DecoratedBox(
      decoration: BoxDecoration(
        color: colors.container,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: colors.stroke),
        boxShadow: const [
          BoxShadow(
            color: Color(0x14000000),
            blurRadius: 24,
            offset: Offset(0, 8),
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.all(6),
        child: Column(
          children: [
            for (var i = 0; i < options.length; i++) ...[
              if (i > 0) const SizedBox(height: 2),
              _SelectMenuOption(
                label: options[i].label,
                selected: options[i].value == value,
                onTap: () => onSelected(options[i].value),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _SelectMenuOption extends StatelessWidget {
  const _SelectMenuOption({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = SpaceFormColors.of(context);
    return Material(
      color: selected ? colors.selectedOption : Colors.transparent,
      borderRadius: BorderRadius.circular(8),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: SizedBox(
          height: 44,
          child: Padding(
            padding: const EdgeInsets.only(left: 12, right: 8),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    label,
                    style: TextStyle(
                      fontSize: 16,
                      height: 20 / 16,
                      fontWeight: selected ? FontWeight.w500 : FontWeight.w400,
                      color: colors.textPrimary,
                    ),
                  ),
                ),
                if (selected)
                  Icon(AppAssets.check, size: 20, color: colors.textPrimary),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Figma "Terms" checkbox: 22px, radius 6, primary fill when ticked.
class SpaceCheckbox extends StatelessWidget {
  const SpaceCheckbox({super.key, required this.value, this.onChanged});

  final bool value;
  final ValueChanged<bool>? onChanged;

  @override
  Widget build(BuildContext context) {
    final colors = SpaceFormColors.of(context);
    return Semantics(
      checked: value,
      enabled: onChanged != null,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onChanged == null ? null : () => onChanged!(!value),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 120),
          width: 22,
          height: 22,
          decoration: BoxDecoration(
            color: value ? colors.primaryFill : colors.container,
            borderRadius: BorderRadius.circular(6),
            border: value ? null : Border.all(color: colors.stroke, width: 1.5),
          ),
          child:
              value
                  ? Icon(AppAssets.check, size: 14, color: colors.onPrimary)
                  : null,
        ),
      ),
    );
  }
}

/// Header of the Figma bottom sheets: handle, title and a close button on
/// the sheet's warm header fill.
class SpaceSheetHeader extends StatelessWidget {
  const SpaceSheetHeader({super.key, required this.title});

  final String title;

  @override
  Widget build(BuildContext context) {
    final colors = SpaceFormColors.of(context);
    return DecoratedBox(
      decoration: BoxDecoration(
        color: colors.sheetHeader,
        border: Border(bottom: BorderSide(color: colors.stroke)),
      ),
      child: Column(
        children: [
          const SizedBox(height: 8),
          Container(
            width: 40,
            height: 4,
            decoration: BoxDecoration(
              color: colors.handle,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 4, 8, 4),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    title,
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w600,
                      color: colors.textPrimary,
                    ),
                  ),
                ),
                IconButton(
                  onPressed: () => Navigator.of(context).pop(),
                  tooltip: MaterialLocalizations.of(context).closeButtonTooltip,
                  icon: Icon(AppAssets.x, size: 24, color: colors.textPrimary),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Shell of the Figma bottom sheets: white body, 24 top corners.
Future<T?> showSpaceSheet<T>(
  BuildContext context, {
  required WidgetBuilder builder,
}) {
  return showModalBottomSheet<T>(
    context: context,
    useRootNavigator: true,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    barrierColor: Colors.black.withValues(alpha: 0.45),
    builder:
        (sheetContext) => Material(
          color: SpaceFormColors.of(sheetContext).container,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
          clipBehavior: Clip.antiAlias,
          child: builder(sheetContext),
        ),
  );
}
