import 'package:flutter/material.dart';
import 'package:flutter_pecha/core/l10n/generated/app_localizations.dart';
import 'package:flutter_pecha/features/group_profile/presentation/widgets/group_event_live_toggles.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  Future<void> pump(
    WidgetTester tester, {
    required ValueChanged<String> onChanged,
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
                language: 'en',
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

    expect(find.text('En'), findsOneWidget);
    expect(find.text('English'), findsNothing);

    await tester.tap(find.text('En'));
    await tester.pumpAndSettle();

    expect(find.text('English'), findsOneWidget);
    expect(find.text('བོད་ཡིག'), findsOneWidget);
    expect(find.text('中文'), findsOneWidget);
  });

  testWidgets('picking a language reports its code and closes the menu', (
    tester,
  ) async {
    String? selected;
    await pump(tester, onChanged: (code) => selected = code);

    await tester.tap(find.text('En'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('བོད་ཡིག'));
    await tester.pumpAndSettle();

    expect(selected, 'bo');
    expect(find.text('བོད་ཡིག'), findsNothing);
  });

  testWidgets('picking the current language reports nothing', (tester) async {
    String? selected;
    await pump(tester, onChanged: (code) => selected = code);

    await tester.tap(find.text('En'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('English'));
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

    await tester.tap(find.text('En'));
    await tester.pumpAndSettle();

    final menu = find.byType(SingleChildScrollView);
    expect(tester.getBottomLeft(menu).dy, lessThanOrEqualTo(500));
    await tester.scrollUntilVisible(
      find.text('日本語'),
      100,
      scrollable: find.descendant(
        of: menu,
        matching: find.byType(Scrollable),
      ),
    );
    await tester.tap(find.text('日本語'));
    await tester.pumpAndSettle();

    expect(selected, 'ja');
  });

  testWidgets('the menu sits 4px under the pill\'s 44px hit area', (
    tester,
  ) async {
    await pump(tester, onChanged: (_) {});
    await tester.tap(find.text('En'));
    await tester.pumpAndSettle();

    final trigger = tester.getRect(find.byType(GroupEventLanguageDropdown));
    final menu = tester.getRect(find.byType(SingleChildScrollView));
    expect(trigger.height, 44);
    expect(menu.top, trigger.bottom + 4);
    expect(menu.right, trigger.right);
    expect(menu.width, 200);
  });

  testWidgets('resizing the window closes the menu', (tester) async {
    tester.view.physicalSize = const Size(800, 600);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    String? selected;
    await pump(tester, onChanged: (code) => selected = code);
    await tester.tap(find.text('En'));
    await tester.pumpAndSettle();
    expect(find.text('English'), findsOneWidget);

    tester.view.physicalSize = const Size(500, 600);
    await tester.pumpAndSettle();

    expect(find.text('English'), findsNothing);
    expect(selected, isNull);
    // The pill still works.
    await tester.tap(find.text('En'));
    await tester.pumpAndSettle();
    expect(find.text('English'), findsOneWidget);
  });

  testWidgets('the menu closes when the pill goes away', (tester) async {
    await pump(tester, onChanged: (_) {});
    await tester.tap(find.text('En'));
    await tester.pumpAndSettle();
    expect(find.text('English'), findsOneWidget);

    await tester.pumpWidget(
      const MaterialApp(
        locale: Locale('en'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(body: SizedBox()),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('English'), findsNothing);
    expect(tester.takeException(), isNull);
  });
}
