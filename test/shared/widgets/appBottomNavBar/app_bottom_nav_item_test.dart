import 'package:flutter/material.dart';
import 'package:flutter_pecha/core/theme/app_colors.dart';
import 'package:flutter_pecha/core/widgets/meditation_icon.dart';
import 'package:flutter_pecha/shared/widgets/appBottomNavBar/app_bottom_nav_item.dart';
import 'package:flutter_test/flutter_test.dart';

AppBottomBarItemModel<int> _item({bool hasBadge = false}) {
  return AppBottomBarItemModel(
    type: 2,
    label: 'Connect',
    selectedWidget: null,
    selectedIconData: Icons.people,
    unSelectedIconData: Icons.people_outline,
    hasBadge: hasBadge,
  );
}

/// The red dot is the only circle filled with the unread colour.
Finder _dot() => find.byWidgetPredicate((widget) {
  if (widget is! Container) return false;
  final decoration = widget.decoration;
  return decoration is BoxDecoration &&
      decoration.shape == BoxShape.circle &&
      decoration.color == AppColors.unreadBadge;
});

AppBottomBarItemModel<int> _drawnItem() {
  return AppBottomBarItemModel(
    type: 1,
    label: 'Practice',
    selectedWidget: null,
    selectedIcon: const MeditationIcon(fill: true),
    unSelectedIcon: const MeditationIcon(),
  );
}

Future<void> _pump(
  WidgetTester tester,
  AppBottomBarItemModel<int> item, {
  int selectedType = 0,
}) {
  return tester.pumpWidget(
    MaterialApp(
      home: Scaffold(
        body: AppBottomNavItem<int>(model: item, selectedType: selectedType),
      ),
    ),
  );
}

void main() {
  testWidgets('a badged tab shows the unread dot', (tester) async {
    await _pump(tester, _item(hasBadge: true));

    expect(_dot(), findsOneWidget);
    expect(find.text('Connect'), findsOneWidget);
  });

  testWidgets('an unbadged tab has no dot', (tester) async {
    await _pump(tester, _item());

    expect(_dot(), findsNothing);
  });

  group('a tab with a drawn icon', () {
    MeditationIcon icon(WidgetTester tester) =>
        tester.widget<MeditationIcon>(find.byType(MeditationIcon));

    testWidgets('shows the outline, sized like the other tabs, when not '
        'selected', (tester) async {
      await _pump(tester, _drawnItem());

      expect(icon(tester).fill, isFalse);
      expect(tester.getSize(find.byType(MeditationIcon)), const Size(24, 24));
      expect(
        IconTheme.of(tester.element(find.byType(MeditationIcon))).color,
        Colors.grey.shade600,
      );
    });

    testWidgets('shows the filled icon in the active colour when selected', (
      tester,
    ) async {
      await _pump(tester, _drawnItem(), selectedType: 1);

      expect(icon(tester).fill, isTrue);
      expect(
        IconTheme.of(tester.element(find.byType(MeditationIcon))).color,
        Colors.black,
      );
    });
  });
}
