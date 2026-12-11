import 'package:flutter/material.dart';
import 'package:flutter_pecha/core/constants/app_assets.dart';
import 'package:flutter_pecha/core/l10n/generated/app_localizations.dart';
import 'package:flutter_pecha/features/group_chat/presentation/widgets/prayer_request_prompt.dart';
import 'package:flutter_pecha/features/group_chat/presentation/widgets/prayer_voice_controls.dart';
import 'package:flutter_test/flutter_test.dart';

const _hint = 'Add a blessing request';

Future<void> _pump(
  WidgetTester tester, {
  VoidCallback? onTap,
  VoidCallback? onMic,
}) {
  return tester.pumpWidget(
    MaterialApp(
      locale: const Locale('en'),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: Scaffold(
        body: Center(
          child: SizedBox(
            width: 350,
            child: PrayerRequestPrompt(
              hintText: _hint,
              onTap: onTap ?? () {},
              onMic: onMic,
            ),
          ),
        ),
      ),
    ),
  );
}

void main() {
  testWidgets('is the design\'s pill: 48 high, text from 16, no plus icon', (
    tester,
  ) async {
    await _pump(tester, onMic: () {});

    final pill = tester.getRect(find.byType(PrayerRequestPrompt));
    expect(pill.height, 48);
    expect(tester.getTopLeft(find.text(_hint)).dx, pill.left + 16);
    expect(tester.widget<Text>(find.text(_hint)).style?.fontSize, 14);
    expect(find.byIcon(AppAssets.plus), findsNothing);
  });

  testWidgets('the mic is 36 with a 20 icon, 8 from the right edge and '
      '8 after the text', (tester) async {
    await _pump(tester, onMic: () {});

    final pill = tester.getRect(find.byType(PrayerRequestPrompt));
    final mic = tester.getRect(
      find.descendant(
        of: find.byType(PrayerMicButton),
        matching: find.byType(InkWell),
      ),
    );
    expect(mic.size, const Size(36, 36));
    expect(mic.right, pill.right - 8);
    expect(mic.center.dy, pill.center.dy);
    expect(tester.widget<Icon>(find.byIcon(AppAssets.microphone)).size, 20);
    // The text is given all the room up to 8 before the mic.
    final textBox = tester.getRect(
      find.ancestor(of: find.text(_hint), matching: find.byType(Expanded)),
    );
    expect(textBox.right, mic.left - 8);
  });

  testWidgets('the pill and the mic are two buttons', (tester) async {
    var taps = 0;
    var mics = 0;
    await _pump(tester, onTap: () => taps++, onMic: () => mics++);

    await tester.tap(find.text(_hint));
    expect((taps, mics), (1, 0));

    await tester.tap(find.byType(PrayerMicButton));
    expect((taps, mics), (1, 1));
  });

  testWidgets('no speech-to-text worker: no mic, the text takes the room', (
    tester,
  ) async {
    await _pump(tester);

    expect(find.byType(PrayerMicButton), findsNothing);
    final pill = tester.getRect(find.byType(PrayerRequestPrompt));
    final textBox = tester.getRect(
      find.ancestor(of: find.text(_hint), matching: find.byType(Expanded)),
    );
    expect(textBox.right, pill.right - 8);
  });
}
