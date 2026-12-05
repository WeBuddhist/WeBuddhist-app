import 'package:flutter/material.dart';
import 'package:flutter_pecha/core/constants/app_assets.dart';
import 'package:flutter_pecha/core/l10n/generated/app_localizations.dart';
import 'package:flutter_pecha/features/group_profile/presentation/widgets/group_event_live_toggles.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  // The pill and the menu both show the native name, so a name is looked up
  // in one or the other.
  final pill = find.byType(GroupEventLanguageDropdown);
  final menu = find.byType(SingleChildScrollView);
  Finder inPill(String text) =>
      find.descendant(of: pill, matching: find.text(text));
  Finder inMenu(String text) =>
      find.descendant(of: menu, matching: find.text(text));

  Future<void> pump(
    WidgetTester tester, {
    required ValueChanged<String> onChanged,
    String language = 'en',
    List<String> languages = const ['en', 'bo', 'zh'],
  }) {
    return tester.pumpWidget(
      MaterialApp(
        locale: const Locale('en'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          appBar: AppBar(
            actions: [
              GroupEventLanguageDropdown(
                language: language,
                languages: languages,
                onChanged: onChanged,
              ),
            ],
          ),
        ),
      ),
    );
  }

  testWidgets('the pill opens a menu of the stream languages', (tester) async {
    await pump(tester, onChanged: (_) {});

    expect(inPill('English'), findsOneWidget);
    expect(menu, findsNothing);

    await tester.tap(pill);
    await tester.pumpAndSettle();

    expect(inMenu('English'), findsOneWidget);
    expect(inMenu('བོད་ཡིག'), findsOneWidget);
    expect(inMenu('中文'), findsOneWidget);
  });

  testWidgets('the pill shows a globe and the language in its own script', (
    tester,
  ) async {
    await pump(
      tester,
      onChanged: (_) {},
      language: 'hi',
      languages: const ['en', 'hi'],
    );

    expect(
      find.descendant(of: pill, matching: find.byIcon(AppAssets.globe)),
      findsOneWidget,
    );
    expect(inPill('हिन्दी'), findsOneWidget);
    expect(inPill('Hi'), findsNothing);
  });

  testWidgets('picking a language reports its code and closes the menu', (
    tester,
  ) async {
    String? selected;
    await pump(tester, onChanged: (code) => selected = code);

    await tester.tap(pill);
    await tester.pumpAndSettle();
    await tester.tap(inMenu('བོད་ཡིག'));
    await tester.pumpAndSettle();

    expect(selected, 'bo');
    expect(menu, findsNothing);
  });

  testWidgets('picking the current language reports nothing', (tester) async {
    String? selected;
    await pump(tester, onChanged: (code) => selected = code);

    await tester.tap(pill);
    await tester.pumpAndSettle();
    await tester.tap(inMenu('English'));
    await tester.pumpAndSettle();

    expect(selected, isNull);
  });

  testWidgets('a long menu scrolls so its last language can be picked', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 500);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    String? selected;
    await pump(
      tester,
      onChanged: (code) => selected = code,
      // Eleven 48px rows: taller than the room under the pill.
      languages: const [
        'en',
        'bo',
        'zh',
        'hi',
        'ne',
        'mn',
        'th',
        'my',
        'vi',
        'mr',
        'ja',
      ],
    );

    await tester.tap(pill);
    await tester.pumpAndSettle();

    expect(tester.getBottomLeft(menu).dy, lessThanOrEqualTo(500));
    await tester.scrollUntilVisible(
      find.text('日本語'),
      100,
      scrollable: find.descendant(of: menu, matching: find.byType(Scrollable)),
    );
    await tester.tap(find.text('日本語'));
    await tester.pumpAndSettle();

    expect(selected, 'ja');
  });

  testWidgets('the menu sits 4px under the pill\'s 44px hit area', (
    tester,
  ) async {
    await pump(tester, onChanged: (_) {});
    await tester.tap(pill);
    await tester.pumpAndSettle();

    final trigger = tester.getRect(pill);
    final menuRect = tester.getRect(menu);
    expect(trigger.height, 44);
    expect(menuRect.top, trigger.bottom + 4);
    expect(menuRect.right, trigger.right);
    expect(menuRect.width, 200);
  });

  testWidgets('resizing the window closes the menu', (tester) async {
    tester.view.physicalSize = const Size(800, 600);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    String? selected;
    await pump(tester, onChanged: (code) => selected = code);
    await tester.tap(pill);
    await tester.pumpAndSettle();
    expect(menu, findsOneWidget);

    tester.view.physicalSize = const Size(500, 600);
    await tester.pumpAndSettle();

    expect(menu, findsNothing);
    expect(selected, isNull);
    // The pill still works.
    await tester.tap(pill);
    await tester.pumpAndSettle();
    expect(menu, findsOneWidget);
  });

  testWidgets('the menu closes when the pill goes away', (tester) async {
    await pump(tester, onChanged: (_) {});
    await tester.tap(pill);
    await tester.pumpAndSettle();
    expect(menu, findsOneWidget);

    await tester.pumpWidget(
      const MaterialApp(
        locale: Locale('en'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(body: SizedBox()),
      ),
    );
    await tester.pumpAndSettle();

    expect(menu, findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('the video / audio switch stays centered whatever the language', (
    tester,
  ) async {
    // Wide enough for every name in the test font, which draws each
    // character a full 16px square.
    tester.view.physicalSize = const Size(600, 800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    Future<double> toggleCenterWith(String language) async {
      await tester.pumpWidget(
        MaterialApp(
          locale: const Locale('en'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(
            appBar: AppBar(
              automaticallyImplyLeading: false,
              titleSpacing: 0,
              title: GroupEventLiveBar(
                start: [
                  SizedBox(
                    width: kToolbarHeight,
                    child: IconButton(
                      icon: const Icon(AppAssets.arrowLeft),
                      onPressed: () {},
                    ),
                  ),
                ],
                toggle: GroupEventMediaToggle(
                  audioOnly: false,
                  onChanged: (_) {},
                ),
                end: GroupEventLanguageDropdown(
                  language: language,
                  languages: const ['en', 'th', 'my'],
                  onChanged: (_) {},
                ),
              ),
            ),
          ),
        ),
      );
      return tester.getCenter(find.byType(GroupEventMediaToggle)).dx;
    }

    expect(await toggleCenterWith('th'), 300);
    expect(await toggleCenterWith('en'), 300);
    expect(await toggleCenterWith('my'), 300);
  });

  testWidgets('without a language menu the switch sits at the end', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(600, 800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    Future<Rect> toggleIn(TextDirection direction) async {
      await tester.pumpWidget(
        MaterialApp(
          locale: const Locale('en'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Directionality(
            textDirection: direction,
            child: Scaffold(
              appBar: AppBar(
                automaticallyImplyLeading: false,
                titleSpacing: 0,
                title: GroupEventLiveBar(
                  start: const [SizedBox(width: kToolbarHeight)],
                  toggle: GroupEventMediaToggle(
                    audioOnly: false,
                    onChanged: (_) {},
                  ),
                ),
              ),
            ),
          ),
        ),
      );
      return tester.getRect(find.byType(GroupEventMediaToggle));
    }

    // 12 from the end, like the language pill.
    expect((await toggleIn(TextDirection.ltr)).right, 600 - 12);
    expect((await toggleIn(TextDirection.rtl)).left, 12);
  });
}
