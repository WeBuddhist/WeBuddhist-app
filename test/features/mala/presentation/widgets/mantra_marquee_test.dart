import 'package:flutter/material.dart';
import 'package:flutter_pecha/features/mala/presentation/widgets/mantra_marquee.dart';
import 'package:flutter_test/flutter_test.dart';

Widget _host(String text, {bool reduceMotion = false, bool animate = true}) {
  return MaterialApp(
    home: Builder(
      builder:
          (context) => MediaQuery(
            data: MediaQuery.of(
              context,
            ).copyWith(disableAnimations: reduceMotion),
            child: Scaffold(
              body: Center(
                child: SizedBox(
                  width: 200,
                  child: MantraMarquee(
                    text: text,
                    style: const TextStyle(fontSize: 20),
                    animate: animate,
                  ),
                ),
              ),
            ),
          ),
    ),
  );
}

const _long =
    'Om Mani Padme Hum Om Mani Padme Hum Om Mani Padme Hum Om Mani Padme Hum';

void main() {
  testWidgets('text that fits still scrolls', (tester) async {
    await tester.pumpWidget(_host('Om'));
    await tester.pump(const Duration(milliseconds: 100));

    expect(tester.binding.hasScheduledFrame, isTrue);
  });

  testWidgets('text that overflows keeps scrolling', (tester) async {
    await tester.pumpWidget(_host(_long));
    await tester.pump(const Duration(milliseconds: 100));

    expect(tester.binding.hasScheduledFrame, isTrue);
  });

  testWidgets('reduced motion stops overflowing text from scrolling', (
    tester,
  ) async {
    await tester.pumpWidget(_host(_long, reduceMotion: true));
    await tester.pump();

    expect(tester.binding.hasScheduledFrame, isFalse);
  });

  testWidgets('play animation off holds the text still', (tester) async {
    await tester.pumpWidget(_host(_long, animate: false));
    await tester.pump();

    expect(tester.binding.hasScheduledFrame, isFalse);
  });

  testWidgets('turning play animation back on resumes scrolling', (
    tester,
  ) async {
    await tester.pumpWidget(_host(_long, animate: false));
    await tester.pump();
    await tester.pumpWidget(_host(_long));
    await tester.pump(const Duration(milliseconds: 100));

    expect(tester.binding.hasScheduledFrame, isTrue);
  });

  group('marqueeFirstX', () {
    const width = 200.0;
    const period = 150.0;

    test('starts in the middle of the line', () {
      expect(marqueeFirstX(width: width, offset: 0, period: period), 100);
    });

    test('moves left from the start point while scrolling in', () {
      expect(marqueeFirstX(width: width, offset: 40, period: period), 60);
      expect(marqueeFirstX(width: width, offset: 100, period: period), 0);
    });

    test('wraps seamlessly after passing the left edge', () {
      expect(marqueeFirstX(width: width, offset: 130, period: period), -30);
      expect(marqueeFirstX(width: width, offset: 250, period: period), 0);
      expect(marqueeFirstX(width: width, offset: 260, period: period), -10);
    });
  });

  testWidgets('switching text keeps scrolling', (tester) async {
    await tester.pumpWidget(_host(_long));
    await tester.pump(const Duration(seconds: 2));
    await tester.pumpWidget(_host('Om Ah Hum'));
    await tester.pump(const Duration(milliseconds: 100));

    expect(tester.binding.hasScheduledFrame, isTrue);
  });
}
