import 'package:flutter/material.dart';
import 'package:flutter_pecha/core/extensions/context_ext.dart';
import 'package:flutter_pecha/features/mala/domain/entities/mala_skin.dart';
import 'package:flutter_pecha/features/mala/presentation/providers/space_malas_providers.dart';
import 'package:flutter_pecha/features/mala/presentation/widgets/mala_bead_tile.dart';
import 'package:flutter_pecha/features/mala/presentation/widgets/mala_beads.dart';
import 'package:flutter_pecha/features/mala/presentation/widgets/mala_sheet_frame.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// What the picker closed with: the chosen skin, or null for Default.
typedef BeadStylePick = ({MalaSkin? skin});

/// The skin the backend gives a new mala when none is chosen (the one the
/// skins list marks default), so Default can show what will really be saved.
/// Null when the list marks none.
MalaSkin? backendDefaultSkin(List<MalaSkin> skins) =>
    skins.where((skin) => skin.isDefault).firstOrNull;

/// Bead style grid for a mala that does not exist yet, as in the Add a mala
/// form. Unlike [BeadStyleSheet] it saves nothing: "Use this style" closes
/// with the pick, and dismissing closes with null.
class SpaceBeadStylePicker extends ConsumerStatefulWidget {
  const SpaceBeadStylePicker({
    super.key,
    required this.spaceId,
    required this.selectedId,
  });

  /// The space whose own skins are offered next to the platform's.
  final String spaceId;

  /// The skin picked so far; null is Default.
  final String? selectedId;

  static Future<BeadStylePick?> show(
    BuildContext context, {
    required String spaceId,
    required String? selectedId,
  }) {
    return showModalBottomSheet<BeadStylePick>(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      useRootNavigator: true,
      builder:
          (_) => FractionallySizedBox(
            heightFactor: 0.62,
            child: SpaceBeadStylePicker(
              spaceId: spaceId,
              selectedId: selectedId,
            ),
          ),
    );
  }

  @override
  ConsumerState<SpaceBeadStylePicker> createState() =>
      _SpaceBeadStylePickerState();
}

class _SpaceBeadStylePickerState extends ConsumerState<SpaceBeadStylePicker> {
  /// The highlighted tile: a skin id, or null for Default.
  late String? _pickedId = widget.selectedId;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final skinsAsync = ref.watch(spaceMalaSkinsProvider(widget.spaceId));
    final skins = skinsAsync.valueOrNull;

    final Widget body;
    if (skins != null) {
      // Default is the backend's default skin, so that skin doesn't get a
      // second tile of its own.
      final fallback = backendDefaultSkin(skins);
      body = GridView.count(
        crossAxisCount: 3,
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
        mainAxisSpacing: 12,
        crossAxisSpacing: 12,
        children: [
          MalaBeadTile(
            key: const ValueKey('space-mala-skin-default'),
            label: l10n.mala_bead_default,
            selected: _pickedId == null,
            onTap: () => setState(() => _pickedId = null),
            bead:
                fallback == null
                    ? const MalaBeadPreview()
                    : MalaSkinPreview(skin: fallback),
          ),
          for (final skin in skins)
            if (skin.id != fallback?.id)
              MalaBeadTile(
                key: ValueKey('space-mala-skin-${skin.id}'),
                label: skin.displayName,
                selected: _pickedId == skin.id,
                onTap: () => setState(() => _pickedId = skin.id),
                bead: MalaSkinPreview(skin: skin),
              ),
        ],
      );
    } else if (skinsAsync.hasError) {
      body = Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(l10n.mala_beads_load_error),
            const SizedBox(height: 12),
            FilledButton(
              onPressed:
                  () => ref.invalidate(spaceMalaSkinsProvider(widget.spaceId)),
              child: Text(l10n.retry),
            ),
          ],
        ),
      );
    } else {
      body = const Center(child: CircularProgressIndicator());
    }

    return MalaSheetFrame(
      title: l10n.mala_bead_style,
      expand: true,
      footer: MalaPrimaryButton(
        label: l10n.mala_use_this_style,
        onPressed:
            skins == null
                ? null
                : () => Navigator.of(context).pop((
                  skin: skins.where((s) => s.id == _pickedId).firstOrNull,
                )),
      ),
      child: body,
    );
  }
}
