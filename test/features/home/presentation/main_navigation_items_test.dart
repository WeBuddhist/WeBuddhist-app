import 'package:flutter/material.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_pecha/core/l10n/generated/app_localizations.dart';
import 'package:flutter_pecha/core/widgets/meditation_icon.dart';
import 'package:flutter_pecha/core/widgets/reels_icon.dart';
import 'package:flutter_pecha/features/auth/presentation/providers/auth_notifier.dart';
import 'package:flutter_pecha/features/auth/presentation/providers/state_providers.dart';
import 'package:flutter_pecha/features/auth/presentation/providers/user_notifier.dart';
import 'package:flutter_pecha/features/auth/presentation/state/auth_state.dart';
import 'package:flutter_pecha/features/auth/presentation/state/user_state.dart';
import 'package:flutter_pecha/features/home/presentation/screens/main_navigation_screen.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

class _Auth extends StateNotifier<AuthState> implements AuthNotifier {
  _Auth() : super(const AuthState(isLoggedIn: false));

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _User extends StateNotifier<UserState> implements UserNotifier {
  _User() : super(const UserState.initial());

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

Widget _app(Widget child) {
  return MaterialApp(
    localizationsDelegates: AppLocalizations.localizationsDelegates,
    supportedLocales: AppLocalizations.supportedLocales,
    home: Scaffold(body: child),
  );
}

/// The tab types [mainNavigationItems] draws, in bar order.
Future<List<int>> _barOrder(WidgetTester tester) async {
  late List<int> types;
  await tester.pumpWidget(
    _app(
      Builder(
        builder: (context) {
          types = [for (final item in mainNavigationItems(context)) item.type];
          return const SizedBox.shrink();
        },
      ),
    ),
  );
  return types;
}

Future<ProviderContainer> _pumpBar(WidgetTester tester) async {
  final container = ProviderContainer(
    overrides: [
      authProvider.overrideWith((ref) => _Auth()),
      userProvider.overrideWith((ref) => _User()),
    ],
  );
  addTearDown(container.dispose);
  await tester.pumpWidget(
    UncontrolledProviderScope(
      container: container,
      child: _app(
        const Align(
          alignment: Alignment.bottomCenter,
          child: MainNavigationBottomBar(),
        ),
      ),
    ),
  );
  return container;
}

void main() {
  tearDown(dotenv.clean);

  group('with the Learn tab on', () {
    setUp(() => dotenv.testLoad(fileInput: 'LEARN_TAB_ENABLED=true\n'));

    testWidgets('the bar reads Home · Learn · Practice · Connect · Me', (
      tester,
    ) async {
      expect(await _barOrder(tester), [
        MainTab.home.index,
        MainTab.learn.index,
        MainTab.practice.index,
        MainTab.connect.index,
        MainTab.me.index,
      ]);
    });

    testWidgets('tab indexes stay what deep links and pushes use', (
      tester,
    ) async {
      // Reordering the bar must never renumber the tabs.
      expect(MainTab.home.index, 0);
      expect(MainTab.practice.index, 1);
      expect(MainTab.connect.index, 2);
      expect(MainTab.me.index, 3);
      expect(MainTab.learn.index, 4);
    });

    testWidgets('Learn shows the reels icon, filled once selected', (
      tester,
    ) async {
      final container = await _pumpBar(tester);

      final labels =
          tester
              .widgetList<Text>(find.byType(Text))
              .map((text) => text.data)
              .toList();
      expect(labels, ['Home', 'Learn', 'Practice', 'Connect', 'Me']);
      expect(tester.widget<ReelsIcon>(find.byType(ReelsIcon)).fill, isFalse);

      // The second item is Learn: tapping it selects MainTab.learn.
      await tester.tap(find.text('Learn'));
      await tester.pumpAndSettle();

      expect(container.read(mainNavigationIndexProvider), MainTab.learn.index);
      expect(tester.widget<ReelsIcon>(find.byType(ReelsIcon)).fill, isTrue);
      // On Learn the bar turns dark whatever the app theme.
      expect(
        Theme.of(tester.element(find.byType(ReelsIcon))).brightness,
        Brightness.dark,
      );
    });

    testWidgets('the third item is Practice', (tester) async {
      final container = await _pumpBar(tester);

      await tester.tap(find.text('Practice'));
      await tester.pumpAndSettle();

      expect(
        container.read(mainNavigationIndexProvider),
        MainTab.practice.index,
      );
      expect(
        tester.widget<MeditationIcon>(find.byType(MeditationIcon)).fill,
        isTrue,
      );
    });
  });

  group('with the Learn tab off', () {
    setUp(() => dotenv.testLoad(fileInput: 'LEARN_TAB_ENABLED=false\n'));

    testWidgets('the bar reads Home · Practice · Connect · Me', (tester) async {
      expect(await _barOrder(tester), [
        MainTab.home.index,
        MainTab.practice.index,
        MainTab.connect.index,
        MainTab.me.index,
      ]);
    });

    testWidgets('no reels icon, and the second item is Practice', (
      tester,
    ) async {
      final container = await _pumpBar(tester);

      expect(find.byType(ReelsIcon), findsNothing);
      final labels =
          tester
              .widgetList<Text>(find.byType(Text))
              .map((text) => text.data)
              .toList();
      expect(labels, ['Home', 'Practice', 'Connect', 'Me']);

      await tester.tap(find.text('Practice'));
      await tester.pump();
      expect(
        container.read(mainNavigationIndexProvider),
        MainTab.practice.index,
      );
    });
  });
}
