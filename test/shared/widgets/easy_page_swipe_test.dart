import 'package:flutter/material.dart';
import 'package:flutter_pecha/shared/widgets/easy_page_swipe.dart';
import 'package:flutter_test/flutter_test.dart';

/// A swipe far too short and slow to turn a page on its own.
const _smallSwipe = Offset(-60, 0);

List<Widget> _pages(int count) => [
  for (var i = 0; i < count; i++) Center(child: Text('page $i')),
];

Future<void> _pumpPageView(
  WidgetTester tester,
  PageController controller, {
  bool easy = true,
  bool padEnds = true,
  int pages = 3,
}) {
  final pageView = PageView(
    controller: controller,
    padEnds: padEnds,
    physics: const ClampingScrollPhysics(),
    children: _pages(pages),
  );
  return tester.pumpWidget(
    MaterialApp(
      home: Scaffold(body: easy ? EasyPageSwipe(child: pageView) : pageView),
    ),
  );
}

/// Moves the finger by [dx] over 50 ms of real time, so the release that
/// follows has a speed and a direction.
Future<void> _moveTimed(TestGesture gesture, double dx) async {
  for (var step = 1; step <= 5; step++) {
    await gesture.moveBy(
      Offset(dx / 5, 0),
      timeStamp: Duration(milliseconds: 1000 + step * 10),
    );
  }
}

void main() {
  late PageController controller;
  tearDown(() => controller.dispose());

  testWidgets('without it, a small swipe springs back', (tester) async {
    controller = PageController();
    await _pumpPageView(tester, controller, easy: false);

    await tester.drag(find.byType(PageView), _smallSwipe);
    await tester.pumpAndSettle();

    expect(controller.page, 0);
  });

  testWidgets('a small swipe turns to the next page', (tester) async {
    controller = PageController();
    await _pumpPageView(tester, controller);

    await tester.drag(find.byType(PageView), _smallSwipe);
    await tester.pumpAndSettle();

    expect(controller.page, 1);
    expect(find.text('page 1'), findsOneWidget);
  });

  testWidgets('a small swipe the other way turns to the previous page', (
    tester,
  ) async {
    controller = PageController(initialPage: 2);
    await _pumpPageView(tester, controller);

    await tester.drag(find.byType(PageView), -_smallSwipe);
    await tester.pumpAndSettle();

    expect(controller.page, 1);
  });

  testWidgets('letting go while moving back stays on the page', (tester) async {
    controller = PageController();
    await _pumpPageView(tester, controller);

    final gesture = await tester.startGesture(
      tester.getCenter(find.byType(PageView)),
    );
    await gesture.moveBy(const Offset(-50, 0));
    await gesture.moveBy(const Offset(-250, 0));
    await tester.pump();
    expect(controller.page, greaterThan(0));

    await _moveTimed(gesture, 100);
    await gesture.up(timeStamp: const Duration(milliseconds: 1050));
    await tester.pumpAndSettle();

    expect(controller.page, 0);
  });

  testWidgets('a long drag still turns one page', (tester) async {
    controller = PageController();
    await _pumpPageView(tester, controller);

    await tester.drag(find.byType(PageView), const Offset(-600, 0));
    await tester.pumpAndSettle();

    expect(controller.page, 1);
  });

  testWidgets('nothing happens before the first page', (tester) async {
    controller = PageController();
    await _pumpPageView(tester, controller);

    await tester.drag(find.byType(PageView), -_smallSwipe);
    await tester.pumpAndSettle();

    expect(controller.page, 0);
  });

  testWidgets('nothing happens after the last page', (tester) async {
    controller = PageController(initialPage: 2);
    await _pumpPageView(tester, controller);

    await tester.drag(find.byType(PageView), _smallSwipe);
    await tester.pumpAndSettle();

    expect(controller.page, 2);
  });

  testWidgets('cards narrower than the screen land on the next card', (
    tester,
  ) async {
    controller = PageController(viewportFraction: 0.8);
    await _pumpPageView(tester, controller, padEnds: false, pages: 4);

    await tester.drag(find.byType(PageView), _smallSwipe);
    await tester.pumpAndSettle();

    expect(controller.page, 1);
    expect(controller.offset, 0.8 * 800);
  });

  testWidgets('a vertical drag turns no page', (tester) async {
    controller = PageController();
    await _pumpPageView(tester, controller);

    await tester.drag(find.byType(PageView), const Offset(0, -200));
    await tester.pumpAndSettle();

    expect(controller.page, 0);
  });

  testWidgets('a scroller nested in a page is left alone', (tester) async {
    controller = PageController();
    final inner = PageController();
    addTearDown(inner.dispose);
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: EasyPageSwipe(
            child: PageView(
              controller: controller,
              children: [
                // Its own small swipes follow Flutter's rule.
                PageView(controller: inner, children: _pages(3)),
                const Text('outer 1'),
              ],
            ),
          ),
        ),
      ),
    );

    await tester.drag(find.byType(PageView).last, _smallSwipe);
    await tester.pumpAndSettle();

    expect(inner.page, 0);
    expect(controller.page, 0);
  });

  group('TabBarView', () {
    Future<TabController> pumpTabs(WidgetTester tester) async {
      controller = PageController();
      await tester.pumpWidget(
        MaterialApp(
          home: DefaultTabController(
            length: 3,
            child: Scaffold(
              appBar: AppBar(
                bottom: const TabBar(
                  tabs: [Tab(text: 'A'), Tab(text: 'B'), Tab(text: 'C')],
                ),
              ),
              body: EasyPageSwipe(child: TabBarView(children: _pages(3))),
            ),
          ),
        ),
      );
      return DefaultTabController.of(tester.element(find.byType(TabBarView)));
    }

    testWidgets('a small swipe goes to the next tab', (tester) async {
      final tabs = await pumpTabs(tester);

      await tester.drag(find.byType(TabBarView), _smallSwipe);
      await tester.pumpAndSettle();

      expect(tabs.index, 1);
      expect(tabs.offset, 0);
      expect(find.text('page 1'), findsOneWidget);
    });

    testWidgets('and back to the previous one', (tester) async {
      final tabs = await pumpTabs(tester);
      tabs.index = 1;
      await tester.pumpAndSettle();

      await tester.drag(find.byType(TabBarView), -_smallSwipe);
      await tester.pumpAndSettle();

      expect(tabs.index, 0);
    });

    testWidgets('tapping a tab still works', (tester) async {
      final tabs = await pumpTabs(tester);

      await tester.tap(find.text('C'));
      await tester.pumpAndSettle();

      expect(tabs.index, 2);
      expect(find.text('page 2'), findsOneWidget);
    });
  });
}
