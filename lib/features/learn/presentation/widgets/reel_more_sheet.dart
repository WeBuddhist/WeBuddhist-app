import 'package:flutter/material.dart';
import 'package:flutter_pecha/core/constants/app_assets.dart';
import 'package:flutter_pecha/core/extensions/context_ext.dart';
import 'package:flutter_pecha/features/learn/presentation/providers/reels_providers.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

/// What the viewer picked in the ••• sheet.
enum ReelMoreChoice { notInterested, report }

/// The ••• sheet: Not interested and Report for this reel, and the
/// device-wide Auto-advance setting. Resolves null when dismissed or when
/// only the setting changed.
Future<ReelMoreChoice?> showReelMoreSheet(BuildContext context) {
  return showModalBottomSheet<ReelMoreChoice>(
    context: context,
    useSafeArea: true,
    showDragHandle: true,
    builder: (_) => const _ReelMoreSheet(),
  );
}

class _ReelMoreSheet extends ConsumerWidget {
  const _ReelMoreSheet();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final autoAdvance = ref.watch(reelAutoAdvanceProvider);
    return SafeArea(
      top: false,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          ListTile(
            leading: const Icon(PhosphorIconsRegular.eyeSlash),
            title: Text(l10n.learn_not_interested),
            onTap: () => Navigator.pop(context, ReelMoreChoice.notInterested),
          ),
          ListTile(
            leading: const Icon(PhosphorIconsRegular.flag),
            title: Text(l10n.learn_report),
            onTap: () => Navigator.pop(context, ReelMoreChoice.report),
          ),
          const Divider(height: 1),
          SwitchListTile.adaptive(
            secondary: const Icon(AppAssets.play),
            title: Text(l10n.learn_auto_advance),
            subtitle: Text(l10n.learn_auto_advance_body),
            value: autoAdvance,
            onChanged: ref.read(reelAutoAdvanceProvider.notifier).set,
          ),
          const SizedBox(height: 8),
        ],
      ),
    );
  }
}
