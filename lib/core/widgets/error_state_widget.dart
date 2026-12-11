import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_pecha/core/error/exceptions.dart';
import 'package:flutter_pecha/core/error/failures.dart';
import 'package:flutter_pecha/core/error/load_error_kind.dart';
import 'package:flutter_pecha/core/error/user_error_text.dart';
import 'package:flutter_pecha/core/extensions/context_ext.dart';

/// A reusable error state widget for displaying user-friendly error messages.
///
/// This widget is designed to be used across all API calls and async operations
/// throughout the app. It provides a consistent error UI with:
/// - An error icon
/// - A title and a message chosen by the cause of the error (no connection,
///   the server, nothing there, ...), never the error's own text
/// - Optional retry button
///
/// Usage:
/// ```dart
/// AsyncValue.when(
///   data: (data) => YourDataWidget(data),
///   loading: () => CircularProgressIndicator(),
///   error: (error, stack) => ErrorStateWidget(error: error),
/// )
/// ```
class ErrorStateWidget extends StatelessWidget {
  /// The error object to display
  final Object error;

  /// Optional callback for retry action
  final VoidCallback? onRetry;

  /// Optional custom error message (overrides auto-generated message)
  final String? customMessage;

  /// Optional custom title (overrides default title)
  final String? customTitle;

  const ErrorStateWidget({
    super.key,
    required this.error,
    this.onRetry,
    this.customMessage,
    this.customTitle,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final kind = errorKindOf(error);
    final errorMessage = customMessage ?? loadErrorKindText(l10n, kind);
    // A caller with its own message and no title keeps the plain "Error":
    // a title by cause could contradict the message it wrote.
    final title =
        customTitle ??
        (customMessage == null ? loadErrorKindTitle(l10n, kind) : null) ??
        l10n.error;

    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            // Error icon
            Icon(
              Icons.error_outline,
              size: 64,
              color: Theme.of(context).colorScheme.error.withValues(alpha: 0.5),
            ),
            const SizedBox(height: 16),

            // Error title
            Text(
              title,
              style: Theme.of(
                context,
              ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w600),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 12),

            // User-friendly error message
            Text(
              errorMessage,
              style: Theme.of(context).textTheme.bodyMedium,
              textAlign: TextAlign.center,
            ),

            // Retry button (if callback provided)
            if (onRetry != null) ...[
              const SizedBox(height: 24),
              ElevatedButton.icon(
                onPressed: onRetry,
                icon: const Icon(Icons.refresh),
                label: Text(l10n.tryAgain),
                style: ElevatedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 24,
                    vertical: 12,
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  /// The cause of [error]. A typed error (a [DioException], an
  /// [AppException], a [Failure]) says its cause by its type. Many providers
  /// keep only the error's text, as a `String` or inside a plain
  /// `Exception(failure.message)`: that text is read for the fixed wording
  /// the error interceptor gives a failed connection, a 401, a 403, a 404
  /// and a 429. Any other text is the server's or the app's fault, never the
  /// person's connection.
  @visibleForTesting
  static LoadErrorKind errorKindOf(Object error) {
    if (error is DioException || error is AppException || error is Failure) {
      return loadErrorKindOf(error);
    }
    final kind = error is String ? null : loadErrorKindOf(error);
    // A socket or timeout error is typed too; only "server" may be a guess.
    if (kind != null && kind != LoadErrorKind.server) return kind;
    final text = error.toString().toLowerCase();
    const offline = [
      'no internet',
      'network error',
      'network is unreachable',
      'socketexception',
      'failed host lookup',
      'connection error',
      'timeout',
      'timed out',
    ];
    if (offline.any(text.contains)) return LoadErrorKind.connection;
    if (text.contains('404') || text.contains('not found')) {
      return LoadErrorKind.missing;
    }
    if (text.contains('401') || text.contains('unauthorized')) {
      return LoadErrorKind.signedOut;
    }
    if (text.contains('403') || text.contains('forbidden')) {
      return LoadErrorKind.forbidden;
    }
    if (text.contains('429') || text.contains('too many requests')) {
      return LoadErrorKind.rateLimited;
    }
    return LoadErrorKind.server;
  }
}
