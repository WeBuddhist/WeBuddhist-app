import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_pecha/core/constants/app_assets.dart';
import 'package:flutter_pecha/core/extensions/context_ext.dart';
import 'package:flutter_pecha/core/theme/app_colors.dart';
import 'package:flutter_pecha/features/space_create/domain/space_create_draft.dart';
import 'package:flutter_pecha/features/space_create/presentation/widgets/space_form_widgets.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

enum SpaceImageSource { photos, presets }

/// 03a / 03c: where the new logo or banner comes from.
Future<SpaceImageSource?> showSpaceImageSourceSheet(
  BuildContext context, {
  required String title,
}) {
  return showSpaceSheet<SpaceImageSource>(
    context,
    builder: (sheetContext) {
      final l10n = sheetContext.l10n;
      // 34 under the options, as drawn; more if the home indicator needs it.
      final bottom = math.max(
        34.0,
        MediaQuery.viewPaddingOf(sheetContext).bottom,
      );
      return Padding(
        padding: EdgeInsets.only(bottom: bottom),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SpaceSheetHeader(title: title),
            _SourceOption(
              icon: AppAssets.image,
              label: l10n.space_create_upload_photo,
              showDivider: true,
              onTap:
                  () => Navigator.of(sheetContext).pop(SpaceImageSource.photos),
            ),
            _SourceOption(
              icon: PhosphorIconsRegular.sparkle,
              label: l10n.space_create_choose_preset,
              onTap:
                  () =>
                      Navigator.of(sheetContext).pop(SpaceImageSource.presets),
            ),
          ],
        ),
      );
    },
  );
}

class _SourceOption extends StatelessWidget {
  const _SourceOption({
    required this.icon,
    required this.label,
    required this.onTap,
    this.showDivider = false,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final bool showDivider;

  @override
  Widget build(BuildContext context) {
    final colors = SpaceFormColors.of(context);
    return InkWell(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 18),
        decoration: BoxDecoration(
          border:
              showDivider
                  ? Border(bottom: BorderSide(color: colors.stroke))
                  : null,
        ),
        child: Row(
          children: [
            Icon(icon, size: 24, color: colors.textPrimary),
            const SizedBox(width: 14),
            Expanded(
              child: Text(
                label,
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w500,
                  color: colors.textPrimary,
                ),
              ),
            ),
            Icon(AppAssets.caretRight, size: 20, color: colors.textPrimary),
          ],
        ),
      ),
    );
  }
}

/// 03b / 03d: a grid of the ready-made images with "Use". Logos sit three
/// to a row on square tiles; banners take a full-width row each.
Future<SpacePresetImage?> showSpacePresetSheet(
  BuildContext context, {
  required String title,
  required List<SpacePresetImage> presets,
  required bool banners,
  SpacePresetImage? selected,
}) {
  return showSpaceSheet<SpacePresetImage>(
    context,
    builder:
        (_) => _PresetSheet(
          title: title,
          presets: presets,
          banners: banners,
          initial: selected ?? presets.first,
        ),
  );
}

class _PresetSheet extends StatefulWidget {
  const _PresetSheet({
    required this.title,
    required this.presets,
    required this.banners,
    required this.initial,
  });

  final String title;
  final List<SpacePresetImage> presets;
  final bool banners;
  final SpacePresetImage initial;

  @override
  State<_PresetSheet> createState() => _PresetSheetState();
}

class _PresetSheetState extends State<_PresetSheet> {
  late SpacePresetImage _selected = widget.initial;

  @override
  Widget build(BuildContext context) {
    final colors = SpaceFormColors.of(context);
    final bottomInset = MediaQuery.viewPaddingOf(context).bottom;

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SpaceSheetHeader(title: widget.title),
        Flexible(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(vertical: 2),
            child: LayoutBuilder(
              builder: (context, constraints) {
                // Three square tiles with 2px between them; a banner row is
                // 98 tall at the design's 390 width.
                final width = constraints.maxWidth;
                final tile = (width - 4) / 3;
                return Wrap(
                  spacing: 2,
                  runSpacing: 2,
                  children: [
                    for (final preset in widget.presets)
                      _PresetTile(
                        preset: preset,
                        width: widget.banners ? width : tile,
                        height: widget.banners ? width * 98 / 390 : tile,
                        banner: widget.banners,
                        selected: preset.id == _selected.id,
                        onTap: () => setState(() => _selected = preset),
                      ),
                  ],
                );
              },
            ),
          ),
        ),
        ColoredBox(
          color: colors.sheetFooter,
          child: Padding(
            padding: EdgeInsets.fromLTRB(20, 12, 20, 24 + bottomInset),
            child: Material(
              color:
                  Theme.of(context).brightness == Brightness.dark
                      ? AppColors.surfaceWhite
                      : const Color(0xFF1B1B1B),
              shape: const StadiumBorder(),
              clipBehavior: Clip.antiAlias,
              child: InkWell(
                onTap: () => Navigator.of(context).pop(_selected),
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 10),
                  child: Center(
                    child: Text(
                      context.l10n.space_create_use,
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w600,
                        color:
                            Theme.of(context).brightness == Brightness.dark
                                ? AppColors.textPrimary
                                : AppColors.surfaceWhite,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _PresetTile extends StatelessWidget {
  const _PresetTile({
    required this.preset,
    required this.width,
    required this.height,
    required this.banner,
    required this.selected,
    required this.onTap,
  });

  final SpacePresetImage preset;
  final double width;
  final double height;
  final bool banner;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = SpaceFormColors.of(context);
    // The logo art is 104 on a 128.66 tile.
    final logoSize = width * 104 / 128.66;
    return Semantics(
      button: true,
      selected: selected,
      child: GestureDetector(
        onTap: onTap,
        child: SizedBox(
          width: width,
          height: height,
          child: ColoredBox(
            color: colors.surface,
            child: Stack(
              fit: StackFit.expand,
              children: [
                if (banner)
                  Image.asset(preset.assetPath, fit: BoxFit.cover)
                else
                  Center(
                    child: Image.asset(
                      preset.assetPath,
                      width: logoSize,
                      height: logoSize,
                    ),
                  ),
                if (selected)
                  const Positioned(
                    right: 7,
                    bottom: 7,
                    child: _SelectedCheck(),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// White ring, blue disc and a white tick, 24 across.
class _SelectedCheck extends StatelessWidget {
  const _SelectedCheck();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 24,
      height: 24,
      padding: const EdgeInsets.all(2),
      decoration: const BoxDecoration(
        color: AppColors.surfaceWhite,
        shape: BoxShape.circle,
      ),
      child: const DecoratedBox(
        decoration: BoxDecoration(
          color: AppColors.brandblue,
          shape: BoxShape.circle,
        ),
        child: Icon(AppAssets.check, size: 14, color: AppColors.surfaceWhite),
      ),
    );
  }
}
