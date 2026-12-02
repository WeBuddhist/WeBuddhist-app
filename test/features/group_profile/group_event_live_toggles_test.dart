import 'package:flutter/material.dart';
import 'package:flutter_pecha/core/l10n/generated/app_localizations.dart';
import 'package:flutter_pecha/features/group_profile/presentation/widgets/group_event_live_toggles.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  Future<void> pump(
    WidgetTester tester, {
    required ValueChanged<String> onChanged,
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
                languages: const ['en', 'bo', 'zh'],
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
}
