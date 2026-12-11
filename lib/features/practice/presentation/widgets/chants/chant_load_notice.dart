import 'package:flutter/material.dart';
import 'package:flutter_pecha/core/error/load_error_kind.dart';
import 'package:flutter_pecha/core/error/user_error_text.dart';
import 'package:flutter_pecha/core/extensions/context_ext.dart';
import 'package:flutter_pecha/core/l10n/generated/app_localizations.dart';
import 'package:flutter_pecha/core/theme/app_colors.dart';

/// The heading and the message for library chants that failed to load with
/// [kind]: no connection, the server or the app's setup, nothing there. The
/// heading is null when the screen's plain one fits. The error's own text is
/// for the log, never the screen.
(String?, String) chantLoadErrorText(
  AppLocalizations l10n,
  LoadErrorKind? kind,
) {
  return switch (kind) {
    LoadErrorKind.server ||
    null => (l10n.error_server_title, l10n.chants_error_server_message),
    final LoadErrorKind kind => (
      loadErrorKindTitle(l10n, kind),
      loadErrorKindText(l10n, kind),
    ),
  };
}

/// A one-line notice inside a chant list: part of it could not be loaded,
/// with a Retry button. Used where a full error screen would hide the
/// chants that did load.
class ChantLoadNotice extends StatelessWidget {
  const ChantLoadNotice({
    super.key,
    required this.message,
    required this.onRetry,
    this.padding = const EdgeInsets.symmetric(horizontal: 20),
  });

  final String message;
  final VoidCallback onRetry;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Padding(
      padding: padding,
      child: Row(
        children: [
          Icon(
            Icons.error_outline,
            size: 18,
            color: Theme.of(context).colorScheme.error.withValues(alpha: 0.7),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              message,
              style: TextStyle(
                fontSize: 13,
                color:
                    isDark
                        ? AppColors.textSecondaryDark
                        : AppColors.textSecondary,
              ),
            ),
          ),
          TextButton(onPressed: onRetry, child: Text(context.l10n.retry)),
        ],
      ),
    );
  }
}
