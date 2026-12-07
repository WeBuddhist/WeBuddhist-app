import 'package:flutter/material.dart';
import 'package:flutter_pecha/core/l10n/generated/app_localizations.dart';
import 'package:flutter_pecha/features/auth/domain/failures/login_failure.dart';
import 'package:flutter_pecha/features/auth/presentation/providers/auth_notifier.dart';
import 'package:flutter_pecha/features/auth/presentation/providers/state_providers.dart';
import 'package:flutter_pecha/features/auth/presentation/screens/login_page.dart';
import 'package:flutter_pecha/features/auth/presentation/state/auth_state.dart';
import 'package:flutter_pecha/features/auth/presentation/utils/auth_analytics.dart';
import 'package:flutter_pecha/features/auth/presentation/widgets/guest_name_sheet.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../../core/analytics/recording_analytics_service.dart';

/// Signs a new guest in as the backend does on a device it has not seen:
/// the login page shows its spinner meanwhile, and the answer is that a name
/// is needed.
class _Auth extends StateNotifier<AuthState> implements AuthNotifier {
  _Auth({this.namedFailure}) : super(const AuthState(isLoggedIn: false));

  /// The answer once a name is given; null signs the guest in.
  final LoginFailureReason? namedFailure;

  int localGuests = 0;

  @override
  Future<LoginFailure?> startGuestAccount({
    String? name,
    required AuthSource source,
  }) async {
    state = state.copyWith(isSigningIn: true);
    await Future<void>.delayed(const Duration(milliseconds: 50));
    state = state.copyWith(isSigningIn: false);
    if (name == null) {
      return const LoginFailure(
        'A new guest needs a name',
        LoginFailureReason.guestNameRequired,
      );
    }
    final failure = namedFailure;
    return failure == null ? null : LoginFailure('refused', failure);
  }

  @override
  Future<void> continueAsGuest({required AuthSource source}) async {
    localGuests++;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

Future<void> _pumpLoginPage(WidgetTester tester, _Auth auth) async {
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        authProvider.overrideWith((ref) => auth),
        authAnalyticsProvider.overrideWithValue(
          AuthAnalytics(RecordingAnalyticsService()),
        ),
      ],
      child: const MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: LoginPage(),
      ),
    ),
  );
  await tester.pump();
}

Future<void> _submitName(WidgetTester tester) async {
  await tester.tap(find.text('Explore as a guest'));
  await tester.pump(const Duration(milliseconds: 60));
  await tester.pumpAndSettle();
  await tester.enterText(find.byType(TextField), 'Tenzin');
  await tester.tap(find.byType(FilledButton));
  await tester.pump(const Duration(milliseconds: 60));
  await tester.pumpAndSettle();
}

void main() {
  for (final reason in [
    LoginFailureReason.tooManyGuestSignups,
    LoginFailureReason.unknown,
    LoginFailureReason.network,
  ]) {
    testWidgets('goes on as a guest without an account on ${reason.name}', (
      tester,
    ) async {
      final auth = _Auth(namedFailure: reason);
      await _pumpLoginPage(tester, auth);
      await _submitName(tester);

      expect(auth.localGuests, 1);
      expect(find.byType(GuestNameSheet), findsNothing);
    });
  }

  testWidgets('a guest who gets an account is not made a local guest', (
    tester,
  ) async {
    final auth = _Auth();
    await _pumpLoginPage(tester, auth);
    await _submitName(tester);

    expect(auth.localGuests, 0);
    expect(find.byType(GuestNameSheet), findsNothing);
  });

  testWidgets('"Explore as guest" asks a new guest for their name', (
    tester,
  ) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authProvider.overrideWith((ref) => _Auth()),
          authAnalyticsProvider.overrideWithValue(
            AuthAnalytics(RecordingAnalyticsService()),
          ),
        ],
        child: const MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: LoginPage(),
        ),
      ),
    );
    await tester.pump();

    await tester.tap(find.text('Explore as a guest'));
    await tester.pump();
    // The buttons give way to the spinner while the guest is signed in.
    expect(find.text('Explore as a guest'), findsNothing);

    await tester.pump(const Duration(milliseconds: 60));
    await tester.pumpAndSettle();

    expect(find.byType(GuestNameSheet), findsOneWidget);
  });
}
