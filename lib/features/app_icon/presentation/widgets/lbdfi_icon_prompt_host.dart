import 'package:flutter/material.dart';
import 'package:flutter_pecha/core/extensions/context_ext.dart';
import 'package:flutter_pecha/features/app_icon/domain/app_icon.dart';
import 'package:flutter_pecha/features/app_icon/presentation/app_icon_actions.dart';
import 'package:flutter_pecha/features/app_icon/presentation/providers/app_icon_providers.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Offers the LBDFI icon once, the first time the tab shell sees that the
/// member is in the ITCC space (on launch, or right after they join).
///
/// The icon never changes without the member tapping "Use LBDFI icon"
/// (App Review Guideline 4.6). "Not now", or closing the dialog, keeps
/// WeBuddhist; either way the member is not asked again and can still switch
/// in Settings.
class LbdfiIconPromptHost extends ConsumerStatefulWidget {
  const LbdfiIconPromptHost({super.key, required this.child});

  final Widget child;

  @override
  ConsumerState<LbdfiIconPromptHost> createState() =>
      _LbdfiIconPromptHostState();
}

class _LbdfiIconPromptHostState extends ConsumerState<LbdfiIconPromptHost> {
  bool _showing = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _maybePrompt(ref.read(lbdfiIconPromptDueProvider));
    });
  }

  Future<void> _maybePrompt(bool due) async {
    if (!due || _showing || !mounted) return;
    _showing = true;
    // Recorded before asking, so a dialog left open when the app is killed
    // does not come back.
    await ref.read(appIconProvider.notifier).markLbdfiPromptAsked();
    if (!mounted) return;

    final l10n = context.l10n;
    final use = await showDialog<bool>(
      context: context,
      useRootNavigator: true,
      builder: (dialogContext) {
        final theme = Theme.of(dialogContext);
        return AlertDialog(
          backgroundColor: theme.scaffoldBackgroundColor,
          title: Text(
            l10n.app_icon_lbdfi_prompt_title,
            style: theme.textTheme.titleLarge?.copyWith(
              fontWeight: FontWeight.w600,
            ),
          ),
          content: Text(
            l10n.app_icon_lbdfi_prompt_body,
            style: theme.textTheme.bodyMedium?.copyWith(
              fontWeight: FontWeight.w500,
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: Text(l10n.app_icon_lbdfi_prompt_not_now),
            ),
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, true),
              child: Text(l10n.app_icon_lbdfi_prompt_use),
            ),
          ],
        );
      },
    );
    _showing = false;
    if (use != true || !mounted) return;
    await chooseAppIcon(
      ref,
      AppIcon.lbdfi,
      messenger: ScaffoldMessenger.maybeOf(context),
      l10n: l10n,
    );
  }

  @override
  Widget build(BuildContext context) {
    ref.listen<bool>(lbdfiIconPromptDueProvider, (_, due) => _maybePrompt(due));
    return widget.child;
  }
}
