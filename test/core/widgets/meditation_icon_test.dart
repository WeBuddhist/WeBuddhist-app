import 'package:flutter/material.dart';
import 'package:flutter_pecha/core/widgets/meditation_icon.dart';
import 'package:flutter_test/flutter_test.dart';

Future<void> _pump(WidgetTester tester, Widget child) {
  return tester.pumpWidget(
    Directionality(
      textDirection: TextDirection.ltr,
      child: Center(child: child),
    ),
  );
}

void main() {
  testWidgets('takes its size from the IconTheme, like an Icon', (
    tester,
  ) async {
    await _pump(
      tester,
      const IconTheme(data: IconThemeData(size: 30), child: MeditationIcon()),
    );

    expect(tester.getSize(find.byType(MeditationIcon)), const Size(30, 30));
  });

  testWidgets('its own size wins over the IconTheme', (tester) async {
    await _pump(
      tester,
      const IconTheme(
        data: IconThemeData(size: 30),
        child: MeditationIcon(size: 18),
      ),
    );

    expect(tester.getSize(find.byType(MeditationIcon)), const Size(18, 18));
  });

  testWidgets('is 24 with no size anywhere', (tester) async {
    await _pump(tester, const MeditationIcon(fill: true));

    expect(tester.getSize(find.byType(MeditationIcon)), const Size(24, 24));
  });
}
