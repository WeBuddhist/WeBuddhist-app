import 'package:flutter/material.dart';
import 'package:flutter_pecha/features/group_profile/presentation/widgets/group_profile_tab_skeleton.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('the boxed grid skeleton spaces its rows like the loaded grid', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: GroupProfileTabSkeleton.box(
            variant: GroupProfileTabSkeletonVariant.grid,
            itemCount: 2,
          ),
        ),
      ),
    );

    final tiles = find.byType(AspectRatio);
    expect(tiles, findsNWidgets(6));
    final firstRow = tester.getRect(tiles.at(0));
    final secondRow = tester.getRect(tiles.at(3));
    expect(
      secondRow.top - firstRow.bottom,
      closeTo(GroupProfileTabSkeleton.gridDelegate.mainAxisSpacing, 0.01),
    );
  });
}
