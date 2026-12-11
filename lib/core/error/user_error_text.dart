import 'package:dio/dio.dart';
import 'package:flutter_pecha/core/error/exceptions.dart';
import 'package:flutter_pecha/core/error/failures.dart';
import 'package:flutter_pecha/core/error/load_error_kind.dart';
import 'package:flutter_pecha/core/l10n/generated/app_localizations.dart';

/// What a person reads when something fails. Every text here is the app's
/// own, translated, and chosen by the cause of the error: nothing from the
/// error itself (a status code, an exception name, the server's sentence) is
/// ever returned. That text belongs in the log.
///
/// Only a failed connection says "check your connection".

/// The heading over a failed load of [kind]; null when nothing is there, for
/// the caller's own "no content" heading.
String? loadErrorKindTitle(AppLocalizations l10n, LoadErrorKind kind) {
  return switch (kind) {
    LoadErrorKind.connection => l10n.error_offline_title,
    LoadErrorKind.missing => null,
    LoadErrorKind.server ||
    LoadErrorKind.signedOut ||
    LoadErrorKind.forbidden ||
    LoadErrorKind.rateLimited => l10n.error_server_title,
  };
}

/// The message for a list, panel or page that failed to load with [kind].
String loadErrorKindText(AppLocalizations l10n, LoadErrorKind kind) {
  return switch (kind) {
    LoadErrorKind.connection => l10n.unableToLoad,
    // A refused session or key (401) is not something the person can fix
    // by signing in: the app renews its own session, and the library's key
    // is the app's. It reads as the service's fault.
    LoadErrorKind.server || LoadErrorKind.signedOut => l10n.error_server_message,
    LoadErrorKind.missing => l10n.noContentAvailable,
    LoadErrorKind.forbidden => l10n.error_no_permission,
    LoadErrorKind.rateLimited => l10n.error_too_many_requests,
  };
}

/// [loadErrorKindText] for anything thrown or returned as a failure.
String loadErrorText(AppLocalizations l10n, Object? error) =>
    loadErrorKindText(l10n, loadErrorKindOf(error));

/// The message after a save, delete or send failed with [error]: for a
/// SnackBar. A screen that knows the error's code shows its own message
/// first and falls back to this.
String actionErrorText(AppLocalizations l10n, Object? error) {
  // A refusal the screen has no message for: not the connection, and not
  // something waiting will fix.
  final inner =
      error is DioException && error.error != null ? error.error : error;
  if (inner is ValidationFailure || inner is ValidationException) {
    return l10n.something_went_wrong;
  }
  return switch (loadErrorKindOf(error)) {
    LoadErrorKind.connection => l10n.error_offline_message,
    LoadErrorKind.server ||
    LoadErrorKind.missing ||
    LoadErrorKind.signedOut => l10n.error_server_message,
    LoadErrorKind.forbidden => l10n.error_no_permission,
    LoadErrorKind.rateLimited => l10n.error_too_many_requests,
  };
}

/// [actionErrorText] for a screen with a message of its own for this action
/// ("Couldn't enrol", "Couldn't publish"): [fallback] says what failed, so
/// it is shown unless the cause is one the person can act on: no
/// connection, no permission, too many requests.
String actionErrorTextOr(
  AppLocalizations l10n,
  Object? error,
  String fallback,
) {
  return switch (loadErrorKindOf(error)) {
    LoadErrorKind.server ||
    LoadErrorKind.missing ||
    LoadErrorKind.signedOut => fallback,
    LoadErrorKind.connection ||
    LoadErrorKind.forbidden ||
    LoadErrorKind.rateLimited => actionErrorText(l10n, error),
  };
}
