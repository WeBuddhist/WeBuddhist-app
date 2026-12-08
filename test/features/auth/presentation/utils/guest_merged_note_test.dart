import 'package:flutter/material.dart';
import 'package:flutter_pecha/core/config/router/app_router.dart';
import 'package:flutter_pecha/core/l10n/generated/app_localizations.dart';
import 'package:flutter_pecha/features/auth/presentation/utils/guest_merged_note.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('says the guest activity was added to the account', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        navigatorKey: rootNavigatorKey,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: const Scaffold(),
      ),
    );

    showGuestMergedNote();
    await tester.pump();

    expect(
      find.text('What you did as a guest was added to your account.'),
      findsOneWidget,
    );
  });
}
