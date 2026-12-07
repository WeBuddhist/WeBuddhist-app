import 'package:flutter/material.dart';
import 'package:flutter_pecha/core/analytics/analytics_providers.dart';
import 'package:flutter_pecha/core/analytics/no_op_analytics_service.dart';
import 'package:flutter_pecha/core/constants/app_assets.dart';
import 'package:flutter_pecha/core/l10n/generated/app_localizations.dart';
import 'package:flutter_pecha/features/auth/presentation/providers/auth_notifier.dart';
import 'package:flutter_pecha/features/auth/presentation/providers/state_providers.dart';
import 'package:flutter_pecha/features/auth/presentation/state/auth_state.dart';
import 'package:flutter_pecha/features/connect/domain/entities/connect_post.dart';
import 'package:flutter_pecha/features/connect/presentation/widgets/connect_feed_action_bar.dart';
import 'package:flutter_pecha/features/connect/presentation/widgets/connect_post_card.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

class _Auth extends StateNotifier<AuthState> implements AuthNotifier {
  _Auth() : super(const AuthState(isLoggedIn: true, isGuest: false));

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

const _longCaption =
    'A long caption that runs well past two lines on a narrow card, so the '
    'card cuts it short and offers more, and only tapping the caption itself '
    'should ever show the rest of what was written here.';

Future<void> _pump(WidgetTester tester) async {
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        analyticsServiceProvider.overrideWithValue(
          const NoOpAnalyticsService(),
        ),
        authProvider.overrideWith((ref) => _Auth()),
      ],
      child: MaterialApp(
        locale: const Locale('en'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: const Scaffold(
          body: Align(
            alignment: Alignment.topCenter,
            child: SizedBox(
              width: 320,
              child: ConnectPostCard(
                post: ConnectPost(
                  id: 'a',
                  groupId: 'g',
                  caption: _longCaption,
                  status: 'PUBLISHED',
                  creatorName: '',
                  groupName: 'Group',
                ),
              ),
            ),
          ),
        ),
      ),
    ),
  );
  await tester.pump();
}

bool _expanded(WidgetTester tester) =>
    find.textContaining('less', findRichText: true).evaluate().isNotEmpty;

void main() {
  testWidgets('blank space around the action bar leaves the caption alone', (
    tester,
  ) async {
    await _pump(tester);
    // The card may stretch taller than its content here, so measure from
    // the action bar rather than the card.
    final bar = tester.getRect(find.byType(ConnectFeedActionBar));
    final heart = tester.getRect(find.byIcon(AppAssets.heart));
    expect(bar.bottom - heart.bottom, greaterThan(4));

    // The strip under the like and comment buttons.
    await tester.tapAt(Offset(heart.center.dx, bar.bottom - 2));
    await tester.pump();
    expect(_expanded(tester), isFalse);

    // The empty end of the action row.
    await tester.tapAt(Offset(bar.right - 8, heart.center.dy));
    await tester.pump();
    expect(_expanded(tester), isFalse);
  });

  testWidgets('tapping the caption still expands and collapses it', (
    tester,
  ) async {
    await _pump(tester);
    expect(_expanded(tester), isFalse);

    await tester.tap(find.textContaining('more', findRichText: true));
    await tester.pump();
    expect(_expanded(tester), isTrue);

    await tester.tap(find.textContaining('less', findRichText: true));
    await tester.pump();
    expect(_expanded(tester), isFalse);
  });
}
