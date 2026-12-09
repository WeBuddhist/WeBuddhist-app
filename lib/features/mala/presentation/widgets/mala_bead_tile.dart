import 'package:flutter/material.dart';
import 'package:flutter_pecha/core/theme/app_colors.dart';
import 'package:flutter_pecha/features/mala/domain/entities/mala_skin.dart';
import 'package:flutter_pecha/features/mala/presentation/providers/mala_providers.dart';
import 'package:flutter_pecha/features/mala/presentation/widgets/mala_beads.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// A server skin drawn like a bead on the strand.
class MalaSkinPreview extends ConsumerWidget {
  const MalaSkinPreview({super.key, required this.skin, this.size = 48});

  final MalaSkin skin;
  final double size;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return MalaBeadPreview(
      size: size,
      imageBytes: ref.watch(malaBeadImageBytesProvider(skin.url)).valueOrNull,
    );
  }
}

/// One choice in a bead style grid; [selected] draws the outline.
class MalaBeadTile extends StatelessWidget {
  const MalaBeadTile({
    super.key,
    required this.label,
    required this.selected,
    required this.onTap,
    required this.bead,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;
  final Widget bead;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final fill = isDark ? AppColors.surfaceDark : AppColors.surfaceWhite;
    final border =
        selected
            ? BorderSide(color: theme.colorScheme.onSurface, width: 2)
            : BorderSide(
              color: isDark ? AppColors.cardBorderDark : AppColors.grey300,
            );

    return Semantics(
      button: true,
      selected: selected,
      label: label,
      child: Material(
        color: fill,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: border,
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Center(child: ExcludeSemantics(child: bead)),
        ),
      ),
    );
  }
}
