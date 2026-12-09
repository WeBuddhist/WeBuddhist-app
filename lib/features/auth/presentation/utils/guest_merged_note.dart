import 'package:flutter/material.dart';
import 'package:flutter_pecha/core/config/router/app_router.dart';
import 'package:flutter_pecha/core/extensions/context_ext.dart';

/// Tells someone who signed in, as a guest, to an account they already had
/// that what they did as a guest was added to it. The merge cannot be undone,
/// so it is said rather than left invisible (a shared phone's guest may not be
/// the account's owner). Shown on the app's root messenger, so it stays up
/// while the sign-in screen closes.
void showGuestMergedNote() {
  final context = rootNavigatorKey.currentContext;
  if (context == null) return;
  ScaffoldMessenger.maybeOf(context)?.showSnackBar(
    SnackBar(content: Text(context.l10n.guest_activity_added_to_account)),
  );
}
