import 'package:flutter/material.dart';
import 'package:flutter_pecha/core/error/failures.dart';
import 'package:flutter_pecha/core/l10n/generated/app_localizations.dart';
import 'package:flutter_pecha/features/reader/presentation/widgets/reader_panels/reader_panel_error.dart';
import 'package:flutter_test/flutter_test.dart';

final _l10n = lookupAppLocalizations(const Locale('en'));

Future<void> _pump(WidgetTester tester, Object error, {VoidCallback? onRetry}) {
  return tester.pumpWidget(
    MaterialApp(
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: Scaffold(
        body: ReaderPanelError(error: error, onRetry: onRetry ?? () {}),
      ),
    ),
  );
}

void main() {
  testWidgets('a server error shows no technical text', (tester) async {
    for (final error in <Object>[
      const ServerFailure('Failed to load segment: HTTP 422: Server error'),
      Exception('Failed to load segment: HTTP 422: Server error'),
    ]) {
      await _pump(tester, error);

      expect(find.text(_l10n.error_server_title), findsOneWidget);
      expect(find.text(_l10n.error_server_message), findsOneWidget);
      expect(find.textContaining('Exception'), findsNothing);
      expect(find.textContaining('HTTP'), findsNothing);
      expect(find.textContaining('Failed to load'), findsNothing);
      expect(find.textContaining('connection'), findsNothing);
    }
  });

  testWidgets('no connection says to check the connection', (tester) async {
    await _pump(
      tester,
      const NetworkFailure('Failed to load segment: No internet connection'),
    );

    expect(find.text(_l10n.error_offline_title), findsOneWidget);
    expect(find.text(_l10n.unableToLoad), findsOneWidget);
    expect(find.textContaining('Failed to load'), findsNothing);
  });

  testWidgets('Retry asks again', (tester) async {
    var retried = 0;
    await _pump(
      tester,
      const ServerFailure('Server error (500)'),
      onRetry: () => retried++,
    );

    await tester.tap(find.text(_l10n.retry));
    expect(retried, 1);
  });
}
