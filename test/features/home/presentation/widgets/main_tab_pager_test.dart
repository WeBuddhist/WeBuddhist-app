import 'package:flutter/material.dart';
import 'package:flutter_pecha/features/home/presentation/screens/main_navigation_screen.dart';
import 'package:flutter_pecha/features/home/presentation/widgets/main_tab_pager.dart';
import 'package:flutter_pecha/shared/widgets/easy_page_swipe.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

/// A stand-in tab: its label, and a counter that only survives if the tab's
/// state is kept.
class _Tab extends StatefulWidget {
  const _Tab(this.index);

  final int index;

  @override
  State<_Tab> createState() => _TabState();
}

class _TabState extends State<_Tab> {
  int _count = 0;

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.topLeft,
      child: GestureDetector(
        onTap: () => setState(() => _count++),
        child: Text('tab${widget.index} count $_count'),
      ),
    );
  }
}

Finder _tab(int index, {bool skipOffstage = true}) =>
    find.textContaining('tab$index ', skipOffstage: skipOffstage);

/// Whether the pager itself is hiding tab [index] (as opposed to a route
/// covering the whole pager).
bool _hiddenByPager(WidgetTester tester, int index) {
  Offstage? nearest;
  tester.element(_tab(index, skipOffstage: false)).visitAncestorElements((
    ancestor,
  ) {
    final widget = ancestor.widget;
    if (widget is! Offstage) return true;
    nearest = widget;
    return false;
  });
  return nearest!.offstage;
}

/// A tab that is one sideways scroller, three screens wide, stopping at its
/// edges like the app's carousels and rails.
class _RailTab extends StatelessWidget {
  const _RailTab(this.index, this.controller);

  final int index;
  final ScrollController controller;

  @override
  Widget build(BuildContext context) {
    return ListView(
      controller: controller,
      scrollDirection: Axis.horizontal,
      physics: const ClampingScrollPhysics(),
      children: [
        for (var page = 0; page < 3; page++)
          SizedBox(
            width: 800,
            child: Text(page == 0 ? 'tab$index rail' : 'page $page'),
          ),
      ],
    );
  }
}

Future<ProviderContainer> _pump(
  WidgetTester tester, {
  bool disableAnimations = false,
  List<Widget> tabs = const [_Tab(0), _Tab(1), _Tab(2), _Tab(3)],
}) async {
  final container = ProviderContainer();
  addTearDown(container.dispose);
  await tester.pumpWidget(
    UncontrolledProviderScope(
      container: container,
      child: MaterialApp(
        builder:
            (context, child) => MediaQuery(
              data: MediaQuery.of(
                context,
              ).copyWith(disableAnimations: disableAnimations),
              child: child!,
            ),
        home: Scaffold(body: MainTabPager(tabs: tabs)),
      ),
    ),
  );
  return container;
}

/// Moves the finger by [dx] over 50 ms of real time starting at [fromMs], so
/// the release that follows has a speed and a direction. Plain `moveBy` calls
/// all share one timestamp and read as a finger standing still.
Future<void> _moveTimed(
  TestGesture gesture,
  double dx, {
  int fromMs = 1000,
}) async {
  for (var step = 1; step <= 5; step++) {
    await gesture.moveBy(
      Offset(dx / 5, 0),
      timeStamp: Duration(milliseconds: fromMs + step * 10),
    );
  }
}

void _select(ProviderContainer container, int index) =>
    container.read(mainNavigationIndexProvider.notifier).state = index;

void main() {
  const halfway = Duration(milliseconds: 150);

  testWidgets('builds only the selected tab at start', (tester) async {
    await _pump(tester);

    expect(_tab(0), findsOneWidget);
    for (final other in [1, 2, 3]) {
      expect(_tab(other, skipOffstage: false), findsNothing);
    }
  });

  testWidgets('slides the next tab in from the right', (tester) async {
    final container = await _pump(tester);

    _select(container, 1);
    await tester.pump();
    await tester.pump(halfway);

    expect(_tab(0), findsOneWidget);
    expect(_tab(1), findsOneWidget);
    expect(tester.getTopLeft(_tab(0)).dx, lessThan(0));
    expect(tester.getTopLeft(_tab(1)).dx, greaterThan(0));

    await tester.pumpAndSettle();

    expect(_tab(1), findsOneWidget);
    expect(tester.getTopLeft(_tab(1)).dx, 0);
    expect(_tab(0), findsNothing);
    expect(_tab(0, skipOffstage: false), findsOneWidget);
  });

  testWidgets('slides an earlier tab in from the left', (tester) async {
    final container = await _pump(tester);
    _select(container, 1);
    await tester.pumpAndSettle();

    _select(container, 0);
    await tester.pump();
    await tester.pump(halfway);

    expect(tester.getTopLeft(_tab(0)).dx, lessThan(0));
    expect(tester.getTopLeft(_tab(1)).dx, greaterThan(0));

    await tester.pumpAndSettle();

    expect(_tab(0), findsOneWidget);
    expect(_tab(1), findsNothing);
  });

  testWidgets('a far tab slides in directly, skipping the tabs between', (
    tester,
  ) async {
    final container = await _pump(tester);
    final width = tester.getSize(find.byType(MainTabPager)).width;

    _select(container, 3);
    await tester.pump();
    await tester.pump(halfway);

    // One page away, not three: it is already on screen at the halfway mark.
    expect(tester.getTopLeft(_tab(3)).dx, inExclusiveRange(0, width));
    expect(_tab(1, skipOffstage: false), findsNothing);
    expect(_tab(2, skipOffstage: false), findsNothing);

    await tester.pumpAndSettle();

    expect(_tab(3), findsOneWidget);
    expect(_tab(1, skipOffstage: false), findsNothing);
    expect(_tab(2, skipOffstage: false), findsNothing);
  });

  testWidgets('keeps a tab\'s state after leaving and returning', (
    tester,
  ) async {
    final container = await _pump(tester);
    await tester.tap(_tab(0));
    await tester.pump();
    expect(find.text('tab0 count 1'), findsOneWidget);

    _select(container, 2);
    await tester.pumpAndSettle();
    _select(container, 0);
    await tester.pumpAndSettle();

    expect(find.text('tab0 count 1'), findsOneWidget);
  });

  testWidgets('a new target during a slide finishes the first one at once', (
    tester,
  ) async {
    final container = await _pump(tester);

    _select(container, 1);
    await tester.pump();
    await tester.pump(halfway);
    _select(container, 2);
    await tester.pump();

    expect(_hiddenByPager(tester, 0), isTrue);

    await tester.pumpAndSettle();

    expect(_tab(2), findsOneWidget);
    expect(_tab(1), findsNothing);
  });

  testWidgets('swaps without a slide when animations are disabled', (
    tester,
  ) async {
    final container = await _pump(tester, disableAnimations: true);

    _select(container, 1);
    await tester.pump();

    expect(_tab(1), findsOneWidget);
    expect(tester.getTopLeft(_tab(1)).dx, 0);
    expect(_tab(0), findsNothing);
    expect(tester.hasRunningAnimations, isFalse);
  });

  testWidgets('swaps without a slide while a pushed page covers it', (
    tester,
  ) async {
    final container = await _pump(tester);
    final navigator = tester.state<NavigatorState>(find.byType(Navigator));
    navigator.push(
      MaterialPageRoute<void>(
        builder: (_) => const Scaffold(body: Text('cover')),
      ),
    );
    await tester.pumpAndSettle();

    _select(container, 1);
    await tester.pump();

    // Already swapped under the cover, so nothing is left to play on return.
    expect(_hiddenByPager(tester, 0), isTrue);
    expect(_hiddenByPager(tester, 1), isFalse);

    navigator.pop();
    await tester.pumpAndSettle();

    expect(_tab(1), findsOneWidget);
    expect(_tab(0), findsNothing);
  });

  group('swipe', () {
    int selected(ProviderContainer container) =>
        container.read(mainNavigationIndexProvider);

    testWidgets('the next tab follows the finger without being selected', (
      tester,
    ) async {
      final container = await _pump(tester);
      final width = tester.getSize(find.byType(MainTabPager)).width;

      final gesture = await tester.startGesture(
        tester.getCenter(find.byType(MainTabPager)),
      );
      await gesture.moveBy(const Offset(-50, 0));
      await gesture.moveBy(const Offset(-200, 0));
      await tester.pump();

      expect(tester.getTopLeft(_tab(0)).dx, lessThan(0));
      expect(tester.getTopLeft(_tab(1)).dx, inExclusiveRange(0, width));
      expect(selected(container), 0);

      await gesture.up();
      await tester.pumpAndSettle();
    });

    testWidgets('a long drag selects the next tab', (tester) async {
      final container = await _pump(tester);

      await tester.drag(find.byType(MainTabPager), const Offset(-500, 0));
      await tester.pumpAndSettle();

      expect(selected(container), 1);
      expect(_tab(1), findsOneWidget);
      expect(tester.getTopLeft(_tab(1)).dx, 0);
      expect(_tab(0), findsNothing);
    });

    testWidgets('a drag to the right selects the previous tab', (tester) async {
      final container = await _pump(tester);
      _select(container, 2);
      await tester.pumpAndSettle();

      await tester.drag(find.byType(MainTabPager), const Offset(500, 0));
      await tester.pumpAndSettle();

      expect(selected(container), 1);
      expect(_tab(1), findsOneWidget);
      expect(_tab(2), findsNothing);
    });

    testWidgets('a short drag selects the next tab', (tester) async {
      final container = await _pump(tester);

      await tester.drag(find.byType(MainTabPager), const Offset(-150, 0));
      await tester.pumpAndSettle();

      expect(selected(container), 1);
      expect(_tab(1), findsOneWidget);
      expect(tester.getTopLeft(_tab(1)).dx, 0);
      expect(_tab(0), findsNothing);
    });

    testWidgets('letting go while moving back selects nothing', (tester) async {
      final container = await _pump(tester);
      final changes = <int>[];
      container.listen<int>(
        mainNavigationIndexProvider,
        (_, next) => changes.add(next),
      );

      final gesture = await tester.startGesture(
        tester.getCenter(find.byType(MainTabPager)),
      );
      await gesture.moveBy(const Offset(-50, 0));
      await gesture.moveBy(const Offset(-400, 0));
      await tester.pump();
      expect(_tab(1), findsOneWidget);

      // Still well pulled in, but the finger is on its way back.
      await _moveTimed(gesture, 150);
      await gesture.up(timeStamp: const Duration(milliseconds: 1050));
      await tester.pumpAndSettle();

      expect(changes, isEmpty);
      expect(_tab(0), findsOneWidget);
      expect(tester.getTopLeft(_tab(0)).dx, 0);
      expect(_hiddenByPager(tester, 1), isTrue);
    });

    testWidgets('tapping the tab that is sliding back out selects it', (
      tester,
    ) async {
      final container = await _pump(tester);

      // A swipe towards tab 1, taken back.
      final gesture = await tester.startGesture(
        tester.getCenter(find.byType(MainTabPager)),
      );
      await gesture.moveBy(const Offset(-50, 0));
      await gesture.moveBy(const Offset(-400, 0));
      await _moveTimed(gesture, 150);
      await gesture.up(timeStamp: const Duration(milliseconds: 1050));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 30));
      expect(selected(container), 0);
      expect(_tab(1), findsOneWidget);

      // Its tab is tapped while it is still on the way out.
      _select(container, 1);
      await tester.pumpAndSettle();

      expect(_tab(1), findsOneWidget);
      expect(tester.getTopLeft(_tab(1)).dx, 0);
      expect(_tab(0), findsNothing);
    });

    testWidgets('a tab dragged almost all the way back is not selected', (
      tester,
    ) async {
      final container = await _pump(tester);
      final width = tester.getSize(find.byType(MainTabPager)).width;

      final gesture = await tester.startGesture(
        tester.getCenter(find.byType(MainTabPager)),
      );
      await gesture.moveBy(const Offset(-50, 0));
      await gesture.moveBy(const Offset(-300, 0));
      await tester.pump();

      // Bring it back until only 10 px of the next tab still shows, then
      // hold still and let go.
      final pulledIn = width - tester.getTopLeft(_tab(1)).dx;
      await gesture.moveBy(Offset(pulledIn - 10, 0));
      await tester.pump();
      expect(width - tester.getTopLeft(_tab(1)).dx, closeTo(10, 0.5));
      await gesture.up();
      await tester.pumpAndSettle();

      expect(selected(container), 0);
      expect(_hiddenByPager(tester, 1), isTrue);
    });

    testWidgets('a short fling selects the next tab', (tester) async {
      final container = await _pump(tester);

      await tester.fling(
        find.byType(MainTabPager),
        const Offset(-150, 0),
        1500,
      );
      await tester.pumpAndSettle();

      expect(selected(container), 1);
      expect(_tab(1), findsOneWidget);
    });

    testWidgets('writes the index once per swipe', (tester) async {
      final container = await _pump(tester);
      final changes = <int>[];
      container.listen<int>(
        mainNavigationIndexProvider,
        (_, next) => changes.add(next),
      );

      await tester.drag(find.byType(MainTabPager), const Offset(-500, 0));
      await tester.pumpAndSettle();

      expect(changes, [1]);
    });

    testWidgets('nothing moves before the first tab', (tester) async {
      final container = await _pump(tester);

      final gesture = await tester.startGesture(
        tester.getCenter(find.byType(MainTabPager)),
      );
      await gesture.moveBy(const Offset(50, 0));
      await gesture.moveBy(const Offset(300, 0));
      await tester.pump();

      expect(tester.getTopLeft(_tab(0)).dx, 0);

      await gesture.up();
      await tester.pumpAndSettle();

      expect(selected(container), 0);
      expect(_tab(0), findsOneWidget);
    });

    testWidgets('nothing moves after the last tab', (tester) async {
      final container = await _pump(tester);
      _select(container, 3);
      await tester.pumpAndSettle();

      final gesture = await tester.startGesture(
        tester.getCenter(find.byType(MainTabPager)),
      );
      await gesture.moveBy(const Offset(-50, 0));
      await gesture.moveBy(const Offset(-300, 0));
      await tester.pump();

      expect(tester.getTopLeft(_tab(3)).dx, 0);

      await gesture.up();
      await tester.pumpAndSettle();

      expect(selected(container), 3);
    });

    testWidgets('a vertical drag does not move the tabs', (tester) async {
      final container = await _pump(tester);

      await tester.drag(find.byType(MainTabPager), const Offset(0, -400));
      await tester.pumpAndSettle();

      expect(selected(container), 0);
      expect(tester.getTopLeft(_tab(0)).dx, 0);
      expect(_tab(1, skipOffstage: false), findsNothing);
    });
  });

  group('a sideways scroller inside a tab', () {
    int selected(ProviderContainer container) =>
        container.read(mainNavigationIndexProvider);

    late ScrollController rail;
    setUp(() => rail = ScrollController());
    tearDown(() => rail.dispose());

    /// Tab [railIndex] is the scroller; the others are plain.
    List<Widget> tabsWithRailAt(int railIndex) => [
      for (var i = 0; i < 4; i++)
        if (i == railIndex) _RailTab(i, rail) else _Tab(i),
    ];

    Future<TestGesture> dragBy(WidgetTester tester, double dx) async {
      final gesture = await tester.startGesture(
        tester.getCenter(find.byType(MainTabPager)),
      );
      await gesture.moveBy(Offset(dx.sign * 50, 0));
      await gesture.moveBy(Offset(dx - dx.sign * 50, 0));
      await tester.pump();
      return gesture;
    }

    testWidgets('moves alone while it has room', (tester) async {
      final container = await _pump(tester, tabs: tabsWithRailAt(0));

      final gesture = await dragBy(tester, -600);

      expect(rail.offset, greaterThan(0));
      expect(_tab(1, skipOffstage: false), findsNothing);

      await gesture.up();
      await tester.pumpAndSettle();

      expect(selected(container), 0);
    });

    testWidgets('at its end, the same drag pulls the next tab in', (
      tester,
    ) async {
      final container = await _pump(tester, tabs: tabsWithRailAt(0));
      rail.jumpTo(rail.position.maxScrollExtent);
      await tester.pump();
      final width = tester.getSize(find.byType(MainTabPager)).width;

      final gesture = await dragBy(tester, -600);

      expect(tester.getTopLeft(_tab(1)).dx, inExclusiveRange(0, width / 2));
      expect(selected(container), 0);

      await gesture.up();
      await tester.pumpAndSettle();

      expect(selected(container), 1);
      expect(_tab(1), findsOneWidget);
      expect(tester.getTopLeft(_tab(1)).dx, 0);
    });

    testWidgets('a drag that starts in the middle stops at the end and moves '
        'no tab', (tester) async {
      final container = await _pump(tester, tabs: tabsWithRailAt(0));
      rail.jumpTo(rail.position.maxScrollExtent - 100);
      await tester.pump();

      final gesture = await dragBy(tester, -700);

      expect(rail.offset, rail.position.maxScrollExtent);
      expect(_tab(1, skipOffstage: false), findsNothing);

      await gesture.up();
      await tester.pumpAndSettle();

      expect(selected(container), 0);

      // Now at its end: the next swipe is passed on.
      await tester.drag(find.byType(MainTabPager), const Offset(-150, 0));
      await tester.pumpAndSettle();

      expect(selected(container), 1);
    });

    testWidgets('at its start, a drag pulls the previous tab in', (
      tester,
    ) async {
      final container = await _pump(tester, tabs: tabsWithRailAt(1));
      _select(container, 1);
      await tester.pumpAndSettle();

      final gesture = await dragBy(tester, 600);
      await gesture.up();
      await tester.pumpAndSettle();

      expect(selected(container), 0);
      expect(_tab(0), findsOneWidget);
    });

    testWidgets('a short passed-on drag selects the next tab', (tester) async {
      final container = await _pump(tester, tabs: tabsWithRailAt(0));
      rail.jumpTo(rail.position.maxScrollExtent);
      await tester.pump();

      final gesture = await dragBy(tester, -150);
      expect(_tab(1), findsOneWidget);
      await gesture.up();
      await tester.pumpAndSettle();

      expect(selected(container), 1);
      expect(_tab(1), findsOneWidget);
      expect(tester.getTopLeft(_tab(1)).dx, 0);
    });

    testWidgets('turning round and letting go on the way back selects '
        'nothing', (tester) async {
      final container = await _pump(tester, tabs: tabsWithRailAt(0));
      rail.jumpTo(rail.position.maxScrollExtent);
      await tester.pump();

      final gesture = await dragBy(tester, -600);
      await _moveTimed(gesture, 200);
      await tester.pump();
      // The tabs came back with the finger, and it is still moving back.
      expect(_tab(1), findsOneWidget);
      await gesture.up(timeStamp: const Duration(milliseconds: 1050));
      await tester.pumpAndSettle();

      expect(selected(container), 0);
      expect(_hiddenByPager(tester, 1), isTrue);
    });

    testWidgets('nothing moves at the start of the first tab', (tester) async {
      final container = await _pump(tester, tabs: tabsWithRailAt(0));

      final gesture = await dragBy(tester, 600);

      expect(tester.getTopLeft(find.text('tab0 rail')).dx, 0);

      await gesture.up();
      await tester.pumpAndSettle();

      expect(selected(container), 0);
    });

    testWidgets('nothing moves at the end of the last tab', (tester) async {
      final container = await _pump(tester, tabs: tabsWithRailAt(3));
      _select(container, 3);
      await tester.pumpAndSettle();
      rail.jumpTo(rail.position.maxScrollExtent);
      await tester.pump();

      final gesture = await dragBy(tester, -600);

      expect(rail.offset, rail.position.maxScrollExtent);
      expect(_hiddenByPager(tester, 0), isTrue);

      await gesture.up();
      await tester.pumpAndSettle();

      expect(selected(container), 3);
    });

    testWidgets('a small swipe on easy-swipe cards turns the card, not the '
        'tab', (tester) async {
      final cards = PageController();
      addTearDown(cards.dispose);
      final container = await _pump(
        tester,
        tabs: [
          EasyPageSwipe(
            child: PageView(
              controller: cards,
              physics: const ClampingScrollPhysics(),
              children: const [Text('card 0'), Text('card 1'), Text('card 2')],
            ),
          ),
          const _Tab(1),
          const _Tab(2),
          const _Tab(3),
        ],
      );

      await tester.drag(find.byType(MainTabPager), const Offset(-60, 0));
      await tester.pumpAndSettle();

      expect(cards.page, 1);
      expect(selected(container), 0);
      expect(_tab(1, skipOffstage: false), findsNothing);

      // On the last card the same small swipe goes on to the next tab.
      cards.jumpToPage(2);
      await tester.pump();
      await tester.drag(find.byType(MainTabPager), const Offset(-60, 0));
      await tester.pumpAndSettle();

      expect(selected(container), 1);
    });
  });
}
