import 'package:flutter/material.dart';
import 'package:flutter_pecha/core/extensions/context_ext.dart';
import 'package:flutter_pecha/core/theme/app_colors.dart';
import 'package:flutter_pecha/core/widgets/cached_network_image_widget.dart';
import 'package:flutter_pecha/features/mala/domain/entities/space_mala.dart';
import 'package:flutter_pecha/features/mala/presentation/providers/mala_providers.dart';
import 'package:flutter_pecha/features/mala/presentation/providers/space_malas_providers.dart';
import 'package:flutter_pecha/features/mala/presentation/widgets/mala_beads.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// The space's own malas above its practices: a "Malas" heading and a
/// two-column grid of tiles. Draws nothing while loading, on a failure (a
/// non-member gets one, since the list is for members) or with no malas,
/// so the practices below never shift for it.
class SpaceMalasSection extends ConsumerWidget {
  const SpaceMalasSection({super.key, required this.spaceId});

  final String spaceId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final malas =
        ref
            .watch(spaceMalasProvider(spaceId))
            .valueOrNull
            ?.getOrElse((_) => const []) ??
        const <SpaceMala>[];
    if (malas.isEmpty) return const SizedBox.shrink();

    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            context.l10n.space_malas_heading,
            strutStyle: context.tibetanStrutStyle(15),
            style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 12),
          LayoutBuilder(
            builder: (context, constraints) {
              const spacing = 16.0;
              final width = (constraints.maxWidth - spacing) / 2;
              return Wrap(
                spacing: spacing,
                runSpacing: spacing,
                children: [
                  for (final mala in malas)
                    SizedBox(width: width, child: SpaceMalaTile(mala: mala)),
                ],
              );
            },
          ),
        ],
      ),
    );
  }
}

/// One space mala: its bead, the deity image as a small badge on the bead
/// when it has one, and its name below.
class SpaceMalaTile extends ConsumerWidget {
  const SpaceMalaTile({super.key, required this.mala});

  static const double _beadSize = 52;
  static const double _badgeSize = 22;

  final SpaceMala mala;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final beadUrl = mala.beadImageUrl;
    final beadBytes =
        beadUrl == null
            ? null
            : ref.watch(malaBeadImageBytesProvider(beadUrl)).valueOrNull;
    final deityUrl = mala.deityImage?.displayUrl;

    return Semantics(
      label: mala.title,
      child: ExcludeSemantics(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            SizedBox(
              width: _beadSize + _badgeSize / 2,
              height: _beadSize + _badgeSize / 4,
              child: Stack(
                children: [
                  MalaBeadPreview(size: _beadSize, imageBytes: beadBytes),
                  if (deityUrl != null)
                    Positioned(
                      right: 0,
                      bottom: 0,
                      child: Container(
                        width: _badgeSize,
                        height: _badgeSize,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          border: Border.all(
                            color:
                                isDark
                                    ? AppColors.surfaceDark
                                    : AppColors.surfaceWhite,
                            width: 2,
                          ),
                        ),
                        child: ClipOval(
                          child: CachedNetworkImageWidget(
                            imageUrl: deityUrl,
                            fit: BoxFit.cover,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 8),
            Text(
              mala.title,
              maxLines: 2,
              textAlign: TextAlign.center,
              overflow: TextOverflow.ellipsis,
              strutStyle: context.tibetanStrutStyle(14),
              style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
            ),
          ],
        ),
      ),
    );
  }
}
