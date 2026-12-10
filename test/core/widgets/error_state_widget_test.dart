import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_pecha/core/error/exceptions.dart';
import 'package:flutter_pecha/core/error/failures.dart';
import 'package:flutter_pecha/core/l10n/generated/app_localizations.dart';
import 'package:flutter_pecha/core/widgets/error_state_widget.dart';
import 'package:flutter_test/flutter_test.dart';

final _l10n = lookupAppLocalizations(const Locale('en'));

Future<void> _pump(
  WidgetTester tester,
  Object error, {
  String? customMessage,
  String? customTitle,
  VoidCallback? onRetry,
}) {
  return tester.pumpWidget(
    MaterialApp(
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: Scaffold(
        body: ErrorStateWidget(
          error: error,
          customMessage: customMessage,
          customTitle: customTitle,
          onRetry: onRetry,
        ),
      ),
    ),
  );
}

DioException _dio(int status, Object error) {
  final request = RequestOptions(path: '/v2/texts');
  return DioException(
    requestOptions: request,
    type: DioExceptionType.badResponse,
    error: error,
    message: 'HTTP $status: Server error',
    response: Response(requestOptions: request, statusCode: status),
  );
}

void main() {
  testWidgets('a server error does not blame the connection', (tester) async {
    for (final error in <Object>[
      _dio(422, const ServerException('HTTP 422: Server error')),
      const ServerFailure('getPlans: Server error (500)'),
      Exception('Failed to load segment: HTTP 422: Server error'),
      'Failed to load chants: HTTP 422: Server error',
      'Failed to load feed: 500',
    ]) {
      await _pump(tester, error);
      expect(find.text(_l10n.error_server_title), findsOneWidget);
      expect(find.text(_l10n.error_server_message), findsOneWidget);
      expect(find.textContaining('connection'), findsNothing);
      expect(find.textContaining('HTTP'), findsNothing);
      expect(find.textContaining('Failed to'), findsNothing);
    }
  });

  testWidgets('no connection says so', (tester) async {
    for (final error in <Object>[
      const NetworkFailure('No internet connection'),
      'Failed to load plans: No internet connection',
      'getPlans: Connection timeout',
      // A provider that rethrew the failure's text: the type is gone, the
      // wording is not.
      Exception('No internet connection'),
      Exception('Failed to load groups: Connection timeout'),
    ]) {
      await _pump(tester, error);
      expect(find.text(_l10n.error_offline_title), findsOneWidget);
      expect(find.text(_l10n.unableToLoad), findsOneWidget);
    }
  });

  testWidgets('nothing there says no content', (tester) async {
    for (final error in <Object>[
      const NotFoundFailure('Resource not found'),
      'Failed to load post: 404',
      Exception('Resource not found'),
    ]) {
      await _pump(tester, error);
      expect(find.text(_l10n.error), findsOneWidget);
      expect(find.text(_l10n.noContentAvailable), findsOneWidget);
    }
  });

  testWidgets('a refused permission or rate limit says which', (tester) async {
    // A refused session or key (401) is the service's fault to the person.
    await _pump(tester, const AuthenticationFailure('Unauthorized'));
    expect(find.text(_l10n.error_server_title), findsOneWidget);
    expect(find.text(_l10n.error_server_message), findsOneWidget);

    await _pump(tester, 'Failed to load group: 403');
    expect(find.text(_l10n.error_no_permission), findsOneWidget);

    await _pump(tester, const RateLimitFailure('Too many requests'));
    expect(find.text(_l10n.error_too_many_requests), findsOneWidget);
  });

  testWidgets('a typed error is not second-guessed by its text', (
    tester,
  ) async {
    // "timeout" is in the text, but the type says the server answered.
    await _pump(tester, const ServerFailure('Gateway timeout (504)'));
    expect(find.text(_l10n.error_server_title), findsOneWidget);
    expect(find.text(_l10n.error_server_message), findsOneWidget);
  });

  testWidgets('the caller\'s own text wins', (tester) async {
    await _pump(
      tester,
      const NetworkFailure('No internet connection'),
      customMessage: 'Chants can\'t be loaded right now.',
    );
    expect(find.text('Chants can\'t be loaded right now.'), findsOneWidget);
    // Its own message, no title: the plain heading, not one by cause.
    expect(find.text(_l10n.error), findsOneWidget);
    expect(find.text(_l10n.error_offline_title), findsNothing);

    await _pump(
      tester,
      'anything',
      customTitle: 'Custom title',
      customMessage: 'Custom message',
    );
    expect(find.text('Custom title'), findsOneWidget);
    expect(find.text('Custom message'), findsOneWidget);
  });

  testWidgets('Retry is offered when there is something to retry', (
    tester,
  ) async {
    var retried = 0;
    await _pump(tester, 'boom', onRetry: () => retried++);
    await tester.tap(find.text(_l10n.tryAgain));
    expect(retried, 1);

    await _pump(tester, 'boom');
    expect(find.text(_l10n.tryAgain), findsNothing);
  });
}
