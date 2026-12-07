import 'package:flutter/material.dart';
import 'package:flutter_pecha/core/l10n/generated/app_localizations.dart';
import 'package:flutter_pecha/core/widgets/live_indicators.dart';
import 'package:flutter_pecha/features/group_profile/presentation/utils/group_event_live_utils.dart';
import 'package:flutter_pecha/features/auth/presentation/providers/auth_notifier.dart';
import 'package:flutter_pecha/features/auth/presentation/providers/state_providers.dart';
import 'package:flutter_pecha/features/auth/presentation/state/auth_state.dart';
import 'package:flutter_pecha/features/group_profile/presentation/widgets/group_event_live_tabs.dart';
import 'package:flutter_pecha/features/group_profile/presentation/widgets/group_event_live_toggles.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

class _Auth extends StateNotifier<AuthState> implements AuthNotifier {
  _Auth(super.state);

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

Widget _app(Widget child, {AuthState? auth}) => ProviderScope(
  overrides: [
    if (auth != null) authProvider.overrideWith((ref) => _Auth(auth)),
  ],
  child: MaterialApp(
    localizationsDelegates: AppLocalizations.localizationsDelegates,
    supportedLocales: AppLocalizations.supportedLocales,
    home: Scaffold(appBar: AppBar(), body: child),
  ),
);

void main() {
  testWidgets('prayer requests come first, then the page content', (
    tester,
  ) async {
    final picked = <int>[];
    await tester.pumpWidget(
      _app(
        GroupEventLiveTabBar(
          otherLabel: 'Plans',
          index: GroupEventLiveTabBar.prayerRequests,
          onChanged: picked.add,
        ),
      ),
    );
    final first = tester.getCenter(find.text('Blessing request'));
    final second = tester.getCenter(find.text('Plans'));
    expect(first.dx, lessThan(second.dx));

    await tester.tap(find.text('Plans'));
    await tester.tap(find.text('Blessing request'));
    expect(picked, [GroupEventLiveTabBar.other]);
  });

  for (final (name, auth) in [
    ('signed out', const AuthState(isLoggedIn: false)),
    (
      'a guest without an account',
      const AuthState(isLoggedIn: true, isGuest: true),
    ),
  ]) {
    testWidgets('invites $name to sign in instead of listing requests', (
      tester,
    ) async {
      await tester.pumpWidget(
        _app(const GroupEventPrayerRequestsTab(eventId: 'e1'), auth: auth),
      );
      expect(
        find.text('Sign in to add blessing requests and pray for others.'),
        findsOneWidget,
      );
      expect(find.text('Sign in'), findsOneWidget);
    });
  }

  testWidgets('the language menu marks the languages streaming live', (
    tester,
  ) async {
    await tester.pumpWidget(
      _app(
        Align(
          alignment: Alignment.topRight,
          child: GroupEventLanguageDropdown(
            language: 'en',
            languages: const ['en', 'bo', 'zh'],
            liveLanguages: const {'bo', 'zh'},
            onChanged: (_) {},
          ),
        ),
      ),
    );
    expect(find.byType(LiveDot), findsNothing);

    await tester.tap(find.byType(GroupEventLanguageDropdown));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 200));
    expect(find.byType(LiveDot), findsNWidgets(2));

    // The dot comes before the language's name, as in the design.
    final zh = find.text(GroupEventLiveUtils.menuLabel('zh'));
    final zhDot = find.descendant(
      of: find.ancestor(of: zh, matching: find.byType(Row)).first,
      matching: find.byType(LiveDot),
    );
    expect(
      tester.getTopRight(zhDot).dx,
      lessThanOrEqualTo(tester.getTopLeft(zh).dx),
    );
  });
}
