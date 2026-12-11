import 'package:flutter/gestures.dart';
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
  int navTaps = 0;

  /// [touchSlop] stands in for the platform's (about 8pt on Android);
  /// [tint] changes what the images look like, as a feed update would.
  Widget build({
    bool reducedMotion = false,
    double? touchSlop,
    bool tint = false,
  }) {
    return MaterialApp(
      builder:
          (context, child) => MediaQuery(
            data: MediaQuery.of(context).copyWith(
              disableAnimations: reducedMotion,
              gestureSettings: DeviceGestureSettings(touchSlop: touchSlop),
            ),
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
                        color: tint ? Colors.black : Colors.primaries[i],
                      ),
                    ),
                ],
              ),
            ),
            const ColoredBox(color: Colors.black),
          ],
        ),
        bottomNavigationBar: GestureDetector(
          key: const ValueKey('nav'),
          behavior: HitTestBehavior.opaque,
          onTap: () => navTaps++,
          child: const SizedBox(height: 80),
        ),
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

  group('on Android, with its 8pt touch slop', () {
    // The first finger drifts toward a pager's axis before the second lands;
    // the pager keeps counting that drift, so the second finger has only a
    // few points left before it would page.
    for (final (name, drift, offset, step, pager) in [
      (
        'feed',
        const Offset(0, 1),
        const Offset(0, 60),
        const Offset(0, 1),
        'feed',
      ),
      (
        'carousel',
        const Offset(-1, 0),
        const Offset(-60, 0),
        const Offset(-1, 0),
        'carousel',
      ),
    ]) {
      testWidgets('a pinch after drift toward the $name pager zooms', (
        tester,
      ) async {
        final app = _Feed();
        await tester.pumpWidget(app.build(touchSlop: 8));
        final pageWidth = _drawnWidth(tester);
        final center = tester.getCenter(_image0);

        final first = await tester.startGesture(center);
        for (var i = 0; i < 5; i++) {
          await first.moveBy(drift);
          await tester.pump(const Duration(milliseconds: 16));
        }
        final second = await tester.startGesture(center + offset);
        for (var i = 0; i < 6; i++) {
          await second.moveBy(step);
          await tester.pump(const Duration(milliseconds: 16));
        }
        expect(_lifted(), isTrue);
        for (var i = 0; i < 20; i++) {
          await second.moveBy(step * 2);
          await tester.pump(const Duration(milliseconds: 16));
        }
        expect(_drawnWidth(tester), greaterThan(pageWidth * 1.3));
        expect(app.feed.page, 0, reason: pager);
        expect(app.carousel.page, 0, reason: pager);

        await first.up();
        await second.up();
        await tester.pumpAndSettle();
        expect(app.feed.page, 0);
        expect(app.carousel.page, 0);
      }, variant: TargetPlatformVariant.only(TargetPlatform.android));
    }

    testWidgets('a one-finger swipe still pages', (tester) async {
      final app = _Feed();
      await tester.pumpWidget(app.build(touchSlop: 8));
      await tester.fling(_image0, const Offset(-300, 0), 1000);
      await tester.pumpAndSettle();
      expect(app.carousel.page, 1);
      expect(app.zoomStarts, 0);
    }, variant: TargetPlatformVariant.only(TargetPlatform.android));
  });

  testWidgets('the page updating while the image is lifted is shown', (
    tester,
  ) async {
    final app = _Feed();
    await tester.pumpWidget(app.build());
    final (first, second) = await _staggeredPinch(tester);
    expect(_lifted(), isTrue);

    // A feed update rebuilds the carousel under the lifted image.
    await tester.pumpWidget(app.build(tint: true));
    expect(tester.takeException(), isNull);
    await tester.pump();
    expect(tester.widget<ColoredBox>(_image0).color, Colors.black);
    expect(_lifted(), isTrue);

    await first.up();
    await second.up();
    await tester.pumpAndSettle();
    expect(tester.widget<ColoredBox>(_image0).color, Colors.black);
  });

  testWidgets('a third finger neither moves the zoom nor keeps it lifted', (
    tester,
  ) async {
    final app = _Feed();
    await tester.pumpWidget(app.build());
    final (first, second) = await _staggeredPinch(tester);
    final zoomed = tester.getRect(_image0);

    final third = await tester.startGesture(
      tester.getCenter(find.byKey(const ValueKey('nav'))),
    );
    await tester.pump(const Duration(milliseconds: 50));
    for (var i = 0; i < 10; i++) {
      await third.moveBy(const Offset(-12, -12));
      await tester.pump(const Duration(milliseconds: 16));
    }
    expect(tester.getRect(_image0), zoomed);

    // The two zoom fingers lift: it springs back with the third still down.
    await first.up();
    await second.up();
    await tester.pumpAndSettle();
    expect(_lifted(), isFalse);
    expect(app.zoomEnds, 1);

    await third.up();
    await tester.pumpAndSettle();
    expect(app.navTaps, 0);
    expect(app.feed.page, 0);
  });

  testWidgets('a finger landing on the nav while zoomed is held', (
    tester,
  ) async {
    final app = _Feed();
    await tester.pumpWidget(app.build());
    final (first, second) = await _staggeredPinch(tester);

    final third = await tester.startGesture(
      tester.getCenter(find.byKey(const ValueKey('nav'))),
    );
    await tester.pump(const Duration(milliseconds: 50));
    await third.up();
    await tester.pump(const Duration(milliseconds: 50));
    expect(app.navTaps, 0);
    expect(_lifted(), isTrue);
    expect(app.feed.page, 0);

    await first.up();
    await second.up();
    await tester.pumpAndSettle();
    expect(app.navTaps, 0);
    expect(app.zoomEnds, 1);
  });

  testWidgets('an image removed while springing back still ends its zoom', (
    tester,
  ) async {
    final app = _Feed();
    await tester.pumpWidget(app.build());
    final (first, second) = await _staggeredPinch(tester);
    await first.up();
    await second.up();
    await tester.pump(const Duration(milliseconds: 60));
    expect(_lifted(), isTrue);

    // The slide goes away mid-spring (the carousel moved on).
    app.carousel.jumpToPage(2);
    await tester.pump();
    expect(tester.takeException(), isNull);
    expect(app.zoomStarts, 1);
    expect(app.zoomEnds, 1);
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(app.zoomEnds, 1);
  });

  testWidgets('it springs back to where the page is now', (tester) async {
    final app = _Feed();
    await tester.pumpWidget(app.build());
    final (first, second) = await _staggeredPinch(tester);

    // The carousel moves under the lifted image (it was still settling).
    app.carousel.jumpTo(100);
    await tester.pump();
    await first.up();
    await second.up();
    await tester.pump();
    for (var i = 0; i < 15; i++) {
      await tester.pump(const Duration(milliseconds: 16));
    }
    // The pager is settling back to the first page meanwhile; the image
    // lands on the page where it is now (a frame behind), not where it was.
    expect(tester.getRect(_image0).left, closeTo(-app.carousel.offset, 4));

    await tester.pumpAndSettle();
    expect(tester.getRect(_image0).left, -app.carousel.offset);
  });
}
