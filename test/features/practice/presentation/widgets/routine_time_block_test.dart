import 'package:flutter/material.dart';
import 'package:flutter_pecha/core/constants/app_assets.dart';
import 'package:flutter_pecha/core/l10n/generated/app_localizations.dart';
import 'package:flutter_pecha/features/practice/data/models/routine_model.dart';
import 'package:flutter_pecha/features/practice/presentation/widgets/routine_time_block.dart';
import 'package:flutter_test/flutter_test.dart';

RoutineItem _item(String title) =>
    RoutineItem(id: title, title: title, type: RoutineItemType.series);

Widget _app(List<RoutineItem> items) => MaterialApp(
  locale: const Locale('en'),
  localizationsDelegates: AppLocalizations.localizationsDelegates,
  supportedLocales: AppLocalizations.supportedLocales,
  home: Scaffold(
    body: SingleChildScrollView(
      child: RoutineTimeBlock(
        time: const TimeOfDay(hour: 8, minute: 0),
        notificationEnabled: true,
        items: items,
        onTimeChanged: () {},
        onTitleChanged: (_) {},
        onTitleEditingDone: () {},
        onNotificationToggle: () {},
        onDelete: () async {},
        onAddSession: () {},
        onReorderItems: (_, __) {},
        onDeleteItem: (_) {},
      ),
    ),
  ),
);

void main() {
  final en = lookupAppLocalizations(const Locale('en'));

  testWidgets('a single-practice block has no collapse caret', (tester) async {
    await tester.pumpWidget(_app([_item('Heart Sutra')]));
    await tester.pumpAndSettle();

    // The time selector's own caretDown is the only caret on the block.
    expect(find.byIcon(AppAssets.caretUp), findsNothing);
    expect(find.byIcon(AppAssets.caretDown), findsOneWidget);
    expect(find.text('Heart Sutra'), findsOneWidget);
    expect(find.text(en.routine_add_session), findsOneWidget);
  });

  testWidgets('an empty block shows the add session button and no caret', (
    tester,
  ) async {
    await tester.pumpWidget(_app(const []));
    await tester.pumpAndSettle();

    expect(find.byIcon(AppAssets.caretUp), findsNothing);
    expect(find.text(en.routine_add_session), findsOneWidget);
  });

  testWidgets('a multi-practice block collapses and expands', (tester) async {
    await tester.pumpWidget(_app([_item('Heart Sutra'), _item('Tara')]));
    await tester.pumpAndSettle();

    expect(find.byIcon(AppAssets.caretUp), findsOneWidget);
    expect(find.text('Heart Sutra'), findsOneWidget);

    await tester.tap(find.byIcon(AppAssets.caretUp));
    await tester.pumpAndSettle();

    expect(find.text('Heart Sutra'), findsNothing);
    expect(find.text('Tara'), findsNothing);
    expect(find.text(en.routine_add_session), findsNothing);

    // Time selector caret plus the collapse caret.
    expect(find.byIcon(AppAssets.caretDown), findsNWidgets(2));
    await tester.tap(find.byIcon(AppAssets.caretDown).last);
    await tester.pumpAndSettle();

    expect(find.text('Heart Sutra'), findsOneWidget);
    expect(find.text(en.routine_add_session), findsOneWidget);
  });
}
