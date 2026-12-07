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
  _Auth() : super(const AuthState(isLoggedIn: false));

  @override
  Future<LoginFailure?> startGuestAccount({
    String? name,
    required AuthSource source,
  }) async {
    state = state.copyWith(isSigningIn: true);
    await Future<void>.delayed(const Duration(milliseconds: 50));
    state = state.copyWith(isSigningIn: false);
    return const LoginFailure(
      'A new guest needs a name',
      LoginFailureReason.guestNameRequired,
    );
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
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
