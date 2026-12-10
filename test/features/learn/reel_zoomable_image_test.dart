import 'package:flutter/material.dart';
import 'package:flutter_pecha/features/learn/presentation/widgets/reel_zoomable_image.dart';
import 'package:flutter_test/flutter_test.dart';

/// The Learn feed in miniature: a vertical feed pager, a page whose media
/// takes double-taps (as `ReelChrome` does), a horizontal carousel of
/// zoomable images inside it, and a bottom nav.
class _Feed {
  final feed = PageController();
  final carousel = PageController();
  int doubleTaps = 0;
  int zoomStarts = 0;
  int zoomEnds = 0;

  Widget build({bool reducedMotion = false}) {
    return MaterialApp(
      builder:
          (context, child) => MediaQuery(
            data: MediaQuery.of(
              context,
            ).copyWith(disableAnimations: reducedMotion),
            child: child!,
          ),
      home: Scaffold(
        body: PageView(
          controller: feed,
          scrollDirection: Axis.vertical,
          children: [
            GestureDetector(
              behavior: HitTestBehavior.opaque,
              onDoubleTap: () => doubleTaps++,
              child: PageView(
                controller: carousel,
                children: [
                  for (var i = 0; i < 3; i++)
                    ReelZoomableImage(
                      onZoomStart: () => zoomStarts++,
                      onZoomEnd: () => zoomEnds++,
                      child: ColoredBox(
                        key: ValueKey('image $i'),
                        color: Colors.primaries[i],
                      ),
                    ),
                ],
              ),
            ),
            const ColoredBox(color: Colors.black),
          ],
        ),
        bottomNavigationBar: const SizedBox(height: 80),
      ),
    );
  }
}

final _image0 = find.byKey(const ValueKey('image 0'));

/// How wide the first image is drawn, transforms included.
double _drawnWidth(WidgetTester tester) => tester.getRect(_image0).width;

/// The image has left the page for the overlay.
bool _lifted() =>
    find
        .ancestor(of: _image0, matching: find.byType(Scaffold))
        .evaluate()
        .isEmpty;

/// The zoom [_staggeredPinch] makes with 10 steps: it is claimed once the
/// fingers are 90pt apart (12pt past the 78pt they landed at), and they end
/// 198pt apart.
const _pinchScale = 198 / 90;

/// Two fingers 80pt apart, the second landing 100ms after the first, then
/// moved apart (or together, [outward] false) 6pt each per frame.
Future<(TestGesture, TestGesture)> _staggeredPinch(
  WidgetTester tester, {
  bool outward = true,
  int steps = 10,
}) async {
  final center = tester.getCenter(_image0);
  final first = await tester.startGesture(center - const Offset(40, 0));
  await tester.pump(const Duration(milliseconds: 50));
  // A resting finger drifts a little before the second one lands.
  await first.moveBy(const Offset(2, 1));
  await tester.pump(const Duration(milliseconds: 50));
  final second = await tester.startGesture(center + const Offset(40, 0));
  await tester.pump(const Duration(milliseconds: 16));
  final step = Offset(outward ? 6 : -6, 0);
  for (var i = 0; i < steps; i++) {
    await first.moveBy(-step);
    await second.moveBy(step);
    await tester.pump(const Duration(milliseconds: 16));
  }
  return (first, second);
}

void main() {
  testWidgets(
    'a staggered pinch zooms the image without paging, then springs back',
    (tester) async {
      final app = _Feed();
      await tester.pumpWidget(app.build());
      final pageWidth = _drawnWidth(tester);

      final (first, second) = await _staggeredPinch(tester);

      // Claimed 90pt apart, released 198pt apart: 2.2x, lifted out of the
      // page and above the nav.
      expect(_drawnWidth(tester), closeTo(pageWidth * _pinchScale, 1));
      expect(_lifted(), isTrue);
      expect(app.zoomStarts, 1);
      expect(app.carousel.page, 0);
      expect(app.feed.page, 0);

      await first.up();
      await second.up();
      await tester.pump();
      // Springing back, not yet home.
      await tester.pump(const Duration(milliseconds: 60));
      expect(_drawnWidth(tester), greaterThan(pageWidth));

      await tester.pumpAndSettle();
      expect(_drawnWidth(tester), pageWidth);
      expect(_lifted(), isFalse);
      expect(_image0, findsOneWidget);
      expect(app.zoomEnds, 1);
      expect(app.carousel.page, 0);
      expect(app.feed.page, 0);

      // The pinch's taps don't pair up with a later tap into a double-tap.
      await tester.tapAt(tester.getCenter(_image0));
      await tester.pump(const Duration(milliseconds: 400));
      expect(app.doubleTaps, 0);
    },
    variant: TargetPlatformVariant.only(TargetPlatform.android),
  );

  testWidgets('a staggered pinch zooms on iOS too', (tester) async {
    final app = _Feed();
    await tester.pumpWidget(app.build());
    final pageWidth = _drawnWidth(tester);

    final (first, second) = await _staggeredPinch(tester);
    expect(_drawnWidth(tester), closeTo(pageWidth * _pinchScale, 1));
    expect(app.carousel.page, 0);
    expect(app.feed.page, 0);

    await first.up();
    await second.up();
    await tester.pumpAndSettle();
    expect(_drawnWidth(tester), pageWidth);
  }, variant: TargetPlatformVariant.only(TargetPlatform.iOS));

  testWidgets('the zoom follows the fingers and stops at 4x', (tester) async {
    final app = _Feed();
    await tester.pumpWidget(app.build());
    final pageWidth = _drawnWidth(tester);

    final (first, second) = await _staggeredPinch(tester, steps: 40);
    expect(_drawnWidth(tester), closeTo(pageWidth * 4, 1));

    // Both fingers move together: the image pans with them.
    final before = tester.getRect(_image0).left;
    await first.moveBy(const Offset(30, 0));
    await second.moveBy(const Offset(30, 0));
    await tester.pump();
    expect(tester.getRect(_image0).left, closeTo(before + 30, 1));

    await first.up();
    await second.up();
    await tester.pumpAndSettle();
    expect(app.carousel.page, 0);
  });

  testWidgets('with reduced motion the image is back at once', (tester) async {
    final app = _Feed();
    await tester.pumpWidget(app.build(reducedMotion: true));
    final pageWidth = _drawnWidth(tester);

    final (first, second) = await _staggeredPinch(tester);
    expect(_lifted(), isTrue);

    await first.up();
    await second.up();
    await tester.pump();
    expect(_lifted(), isFalse);
    expect(_drawnWidth(tester), pageWidth);
    expect(app.zoomEnds, 1);
  });

  testWidgets('pinching in is left for other gestures', (tester) async {
    final app = _Feed();
    await tester.pumpWidget(app.build());

    final (first, second) = await _staggeredPinch(tester, outward: false);
    expect(_lifted(), isFalse);
    expect(app.zoomStarts, 0);

    await first.up();
    await second.up();
    await tester.pumpAndSettle();
  });

  testWidgets('one-finger swipes still page the carousel and the feed', (
    tester,
  ) async {
    final app = _Feed();
    await tester.pumpWidget(app.build());

    await tester.fling(_image0, const Offset(-300, 0), 1000);
    await tester.pumpAndSettle();
    expect(app.carousel.page, 1);

    await tester.fling(
      find.byKey(const ValueKey('image 1')),
      const Offset(0, -300),
      1000,
    );
    await tester.pumpAndSettle();
    expect(app.feed.page, 1);
    expect(app.zoomStarts, 0);
  });

  testWidgets('taps and double-taps on the image still reach the page', (
    tester,
  ) async {
    final app = _Feed();
    await tester.pumpWidget(app.build());

    final center = tester.getCenter(_image0);
    await tester.tapAt(center);
    await tester.pump(const Duration(milliseconds: 50));
    await tester.tapAt(center);
    await tester.pumpAndSettle();
    expect(app.doubleTaps, 1);
  });

  testWidgets('a second finger after the first has paged does not zoom', (
    tester,
  ) async {
    final app = _Feed();
    await tester.pumpWidget(app.build());

    final center = tester.getCenter(_image0);
    final first = await tester.startGesture(center);
    for (var i = 0; i < 5; i++) {
      await first.moveBy(const Offset(-10, 0));
      await tester.pump(const Duration(milliseconds: 16));
    }
    expect(app.carousel.page, greaterThan(0));

    final second = await tester.startGesture(center + const Offset(60, 0));
    for (var i = 0; i < 5; i++) {
      await second.moveBy(const Offset(10, 0));
      await tester.pump(const Duration(milliseconds: 16));
    }
    expect(_lifted(), isFalse);
    expect(app.zoomStarts, 0);

    await first.up();
    await second.up();
    await tester.pumpAndSettle();
  });
}
