import 'package:flutter/material.dart';
import 'package:flutter_pecha/features/auth/presentation/widgets/apple_button_colors.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('light theme: black button, white logo and label', () {
    final colors = AppleButtonColors.forBrightness(Brightness.light);
    expect(colors.background, Colors.black);
    expect(colors.foreground, Colors.white);
  });

  test('dark theme: white button, black logo and label', () {
    final colors = AppleButtonColors.forBrightness(Brightness.dark);
    expect(colors.background, Colors.white);
    expect(colors.foreground, Colors.black);
  });

  testWidgets('of(context) follows the theme around it', (tester) async {
    Future<AppleButtonColors> colorsUnder(ThemeData theme) async {
      late AppleButtonColors colors;
      await tester.pumpWidget(
        // A plain Theme, not MaterialApp: MaterialApp animates between
        // themes, so the first frame after a switch still has the old one.
        Theme(
          data: theme,
          child: Builder(
            builder: (context) {
              colors = AppleButtonColors.of(context);
              return const SizedBox.shrink();
            },
          ),
        ),
      );
      return colors;
    }

    expect((await colorsUnder(ThemeData.light())).background, Colors.black);
    expect((await colorsUnder(ThemeData.dark())).background, Colors.white);
  });
}
