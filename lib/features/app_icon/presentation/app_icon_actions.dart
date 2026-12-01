import 'package:flutter/material.dart';
import 'package:flutter_pecha/core/l10n/generated/app_localizations.dart';
import 'package:flutter_pecha/features/app_icon/domain/app_icon.dart';
import 'package:flutter_pecha/features/app_icon/presentation/providers/app_icon_providers.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Switches the home-screen icon to [icon] after the member picked it, and
/// tells them through [messenger] when it will show (Android swaps it once
/// the app is in the background) or that the device refused.
///
/// Reads everything it needs before the first await, so it can run after the
/// sheet or dialog that [ref] belongs to has closed.
Future<void> chooseAppIcon(
  WidgetRef ref,
  AppIcon icon, {
  required ScaffoldMessengerState? messenger,
  required AppLocalizations l10n,
}) async {
  if (ref.read(appIconProvider).selected == icon) return;
  final notifier = ref.read(appIconProvider.notifier);
  final appliesLater = ref.read(appIconPlatformProvider).appliesInBackground;

  final applied = await notifier.select(icon);
  if (!applied) {
    messenger?.showSnackBar(
      SnackBar(content: Text(l10n.app_icon_change_failed)),
    );
  } else if (appliesLater) {
    messenger?.showSnackBar(
      SnackBar(content: Text(l10n.app_icon_applies_on_leave)),
    );
  }
}
