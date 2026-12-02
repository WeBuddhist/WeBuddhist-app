import 'package:flutter/material.dart';
import 'package:flutter_pecha/core/analytics/analytics_providers.dart';
import 'package:flutter_pecha/core/config/router/app_router.dart';
import 'package:flutter_pecha/core/config/router/app_routes.dart';
import 'package:flutter_pecha/features/auth/presentation/providers/auth_notifier.dart';
import 'package:flutter_pecha/features/auth/presentation/providers/state_providers.dart';
import 'package:flutter_pecha/features/auth/presentation/state/auth_state.dart';
import 'package:flutter_pecha/features/group_profile/presentation/screens/group_profile_screen.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../analytics/recording_analytics_service.dart';

class _Auth extends StateNotifier<AuthState> implements AuthNotifier {
  _Auth() : super(const AuthState(isLoggedIn: true));

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  testWidgets('the space route hands a known source to its screen', (
    tester,
  ) async {
    final container = ProviderContainer(
      overrides: [
        authProvider.overrideWith((ref) => _Auth()),
        analyticsServiceProvider.overrideWithValue(RecordingAnalyticsService()),
      ],
    );
    addTearDown(container.dispose);
    await tester.pumpWidget(const SizedBox());
    final context = tester.element(find.byType(SizedBox));
    final configuration = container.read(appRouterProvider).configuration;

    // The page the real route builds, without its data loading.
    GroupProfileScreen open(String? source) {
      final matches = configuration.findMatch(
        Uri.parse(AppRoutes.groupProfilePath('g1', source: source)),
      );
      final route = matches.last.route;
      expect(route.name, 'home-group-profile');
      final state = matches.last.buildState(configuration, matches);
      return route.builder!(context, state) as GroupProfileScreen;
    }

    expect(open('search').groupId, 'g1');
    expect(open('search').analyticsSource, 'search');
    expect(open('made_up').analyticsSource, isNull);
    expect(open(null).analyticsSource, isNull);
  });
}
