import 'package:dio/dio.dart';
import 'package:flutter/gestures.dart' show kDoubleTapTimeout;
import 'package:flutter/material.dart';
import 'package:flutter_pecha/core/constants/app_assets.dart';
import 'package:flutter_pecha/core/l10n/generated/app_localizations.dart';
import 'package:flutter_pecha/features/learn/data/datasource/reels_remote_datasource.dart';
import 'package:flutter_pecha/features/learn/domain/entities/reel.dart';
import 'package:flutter_pecha/features/learn/presentation/providers/reels_providers.dart';
import 'package:flutter_pecha/features/learn/presentation/screens/learn_screen.dart';
import 'package:flutter_pecha/features/learn/presentation/widgets/reel_chrome.dart';
import 'package:flutter_pecha/features/learn/presentation/widgets/reel_post_info.dart';
import 'package:flutter_pecha/features/learn/presentation/widgets/reel_progress_bar.dart';
import 'package:flutter_pecha/features/learn/presentation/widgets/reel_rail.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

Reel _reel(String id) => Reel(
  id: id,
  type: ReelType.carousel,
  space: const ReelSpace(id: 's', name: 'Space'),
  caption: 'Caption $id',
  language: 'EN',
  // Asset paths: no network in tests.
  images: const [ReelImage(url: 'assets/none.webp')],
  counts: const ReelCounts(),
  viewer: const ReelViewer(),
);

/// A server with three carousel reels and no more; none with [empty].
class _ThreeReels extends ReelsRemoteDatasource {
  _ThreeReels() : super(dio: Dio());

  bool empty = false;

  @override
  Future<ReelFeedPage> fetchFeed({
    required ReelFeedTab tab,
    String? cursor,
    int limit = 10,
    String? startPostId,
    List<String>? languages,
    String? translationLanguage,
  }) async => ReelFeedPage(
    reels: empty ? const [] : [_reel('r1'), _reel('r2'), _reel('r3')],
  );

  @override
  Future<void> sendEvents(List<ReelEvent> events) async {}
}

Widget _app(Widget home, {List<Override> overrides = const []}) =>
    ProviderScope(
      overrides: overrides,
      child: MaterialApp(
        locale: const Locale('en'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: home,
      ),
    );

/// Two fingers on the middle of [on] (the Learn screen by default), closing
/// (or opening) to [scale] of their starting distance, a frame per step so
/// the screen rebuilds while they're down. [axis] is the direction the
/// fingers lie along (horizontal by default).
Future<void> _pinch(
  WidgetTester tester,
  double scale, {
  Offset axis = const Offset(1, 0),
  Finder? on,
}) async {
  final centre = tester.getCenter(on ?? find.byType(LearnScreen));
  const half = 100.0;
  final a = await tester.startGesture(centre - axis * half);
  final b = await tester.startGesture(centre + axis * half, pointer: 2);
  // In steps, as fingers move.
  for (var i = 1; i <= 5; i++) {
    final d = half * (1 + (scale - 1) * i / 5);
    await a.moveTo(centre - axis * d);
    await b.moveTo(centre + axis * d);
    await tester.pump();
  }
  await a.up();
  await b.up();
  await tester.pumpAndSettle();
}

final _exit = find.byIcon(AppAssets.cornersIn).hitTestable();

void _expectClean(bool clean) {
  final shown = clean ? findsNothing : findsOneWidget;
  expect(find.byType(ReelRail).hitTestable(), shown);
  expect(find.byType(ReelPostInfo).hitTestable(), shown);
  expect(find.text('For you').hitTestable(), shown);
  expect(_exit, clean ? findsOneWidget : findsNothing);
}

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  Future<_ThreeReels> pumpFeed(WidgetTester tester) async {
    final remote = _ThreeReels();
    await tester.pumpWidget(
      _app(
        const LearnScreen(),
        overrides: [
          reelViewerSignedInProvider.overrideWithValue(true),
          reelsRemoteDatasourceProvider.overrideWithValue(remote),
          reelFeedProvider.overrideWith(
            (ref, tab) => ReelFeedNotifier(
              tab: tab,
              datasource: remote,
              translationLanguage: () => 'en',
            ),
          ),
        ],
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Caption r1'), findsOneWidget);
    return remote;
  }

  testWidgets('pinching in hides the rail, post info and tabs and shows '
      'the exit button; it lasts to the next reel; the button undoes it', (
    tester,
  ) async {
    await pumpFeed(tester);
    _expectClean(false);

    await _pinch(tester, 0.6);
    _expectClean(true);
    // The button's own label: matched on the widget, since some Flutter
    // versions also report it on the page that holds it.
    expect(
      find.byWidgetPredicate(
        (w) =>
            w is Semantics &&
            w.properties.label == 'Show post details and buttons',
      ),
      findsOneWidget,
    );

    // Swipe up to the next reel: still clean.
    await tester.fling(find.byType(LearnScreen), const Offset(0, -400), 1500);
    await tester.pumpAndSettle();
    expect(find.text('Caption r2'), findsOneWidget);
    _expectClean(true);

    await tester.tap(_exit);
    await tester.pumpAndSettle();
    _expectClean(false);
    expect(find.text('Caption r2').hitTestable(), findsOneWidget);
  });

  testWidgets('a two-finger pinch does not page the feed, and pinching out '
      'on a carousel leaves clean view on (zoom owns that)', (tester) async {
    await pumpFeed(tester);
    await _pinch(tester, 0.6);
    _expectClean(true);
    // Still on the first reel.
    expect(find.text('Caption r1'), findsOneWidget);

    await _pinch(tester, 1.6);
    _expectClean(true);
  });

  testWidgets('a vertical pinch-in enters clean view without paging the '
      'feed', (tester) async {
    await pumpFeed(tester);
    await _pinch(tester, 0.5, axis: const Offset(0, 1));
    _expectClean(true);
    expect(find.text('Caption r1'), findsOneWidget);
    expect(find.text('Caption r2'), findsNothing);
  });

  testWidgets('a feed with no reels to show leaves clean view, so the tabs '
      'come back and stay back', (tester) async {
    final remote = await pumpFeed(tester);
    await _pinch(tester, 0.6);
    _expectClean(true);

    // E.g. a guest signs in from a double-tap and For you reloads empty.
    final container = ProviderScope.containerOf(
      tester.element(find.byType(LearnScreen)),
    );
    remote.empty = true;
    await container
        .read(reelFeedProvider(ReelFeedTab.forYou).notifier)
        .refresh();
    await tester.pumpAndSettle();
    expect(find.text('Nothing to watch yet'), findsOneWidget);
    expect(find.text('For you').hitTestable(), findsOneWidget);
    expect(find.text('Following').hitTestable(), findsOneWidget);

    // Reels again: clean view stays off.
    remote.empty = false;
    await container
        .read(reelFeedProvider(ReelFeedTab.forYou).notifier)
        .refresh();
    await tester.pumpAndSettle();
    _expectClean(false);
  });

  testWidgets('leaving the Learn screen turns clean view off', (tester) async {
    await pumpFeed(tester);
    await _pinch(tester, 0.6);
    _expectClean(true);

    // The tab bar builds only the selected tab, so leaving disposes it.
    await tester.pumpWidget(const SizedBox());
    await pumpFeed(tester);
    _expectClean(false);
  });

  group('ReelChrome', () {
    late int taps;
    late int doubleTaps;
    late int longPresses;
    late List<bool> changes;

    final handlers = ReelHandlers(
      onToggleLike: (_) {},
      onDoubleTapLike: (_) {
        doubleTaps++;
        return true;
      },
      onComments: (_) {},
      onToggleSave: (_) {},
      onShare: (_) {},
      onMore: (_) {},
      onOpenSpace: (_) {},
      onJoin: (_) {},
      onFullTeaching: (_) {},
    );

    setUp(() {
      taps = 0;
      doubleTaps = 0;
      longPresses = 0;
      changes = [];
    });

    Widget chrome({
      required bool clean,
      bool pinchOutExits = true,
      Widget? progress,
    }) => _app(
      ReelChrome(
        reel: _reel('r1'),
        handlers: handlers,
        media: const SizedBox.expand(),
        cleanView: clean,
        onCleanViewChanged: changes.add,
        pinchOutExits: pinchOutExits,
        progress: progress,
        onTap: () => taps++,
        onLongPressStart: (_) => longPresses++,
        onLongPressEnd: () {},
      ),
    );

    /// A chrome whose clean view follows its own requests, like the screen.
    Widget liveChrome({required bool pinchOutExits}) {
      var clean = false;
      return _app(
        StatefulBuilder(
          builder:
              (context, setState) => ReelChrome(
                reel: _reel('r1'),
                handlers: handlers,
                media: const SizedBox.expand(),
                cleanView: clean,
                pinchOutExits: pinchOutExits,
                onCleanViewChanged: (value) {
                  changes.add(value);
                  setState(() => clean = value);
                },
              ),
        ),
      );
    }

    testWidgets('on a carousel, pinching in again after the exit button '
        'enters clean view again', (tester) async {
      // Entering clean view mid-pinch used to drop the recognizer with the
      // fingers still down, so the next pinch was ignored.
      await tester.pumpWidget(liveChrome(pinchOutExits: false));
      await _pinch(tester, 0.6, on: find.byType(ReelChrome));
      expect(changes, [true]);

      await tester.tap(_exit);
      await tester.pumpAndSettle();
      expect(changes, [true, false]);

      await _pinch(tester, 0.6, on: find.byType(ReelChrome));
      expect(changes, [true, false, true]);
      expect(_exit, findsOneWidget);
    });

    testWidgets('the exit button sits clear of the progress bar', (
      tester,
    ) async {
      await tester.pumpWidget(
        chrome(
          clean: true,
          progress: ReelProgressBar(
            position: const Duration(seconds: 10),
            duration: const Duration(seconds: 10),
            expanded: true,
            onScrubStart: () {},
            onScrub: (_) {},
            onScrubEnd: (_) {},
          ),
        ),
      );
      final button = tester.getRect(
        find
            .ancestor(
              of: find.byIcon(AppAssets.cornersIn),
              matching: find.byType(GestureDetector),
            )
            .first,
      );
      final bar = tester.getRect(find.byType(ReelProgressBar));
      expect(button.height, greaterThanOrEqualTo(44));
      expect(button.overlaps(bar), isFalse);
      expect(button.bottom, lessThanOrEqualTo(bar.top));
    });

    testWidgets('tap, double-tap and long press still work in clean view', (
      tester,
    ) async {
      await tester.pumpWidget(chrome(clean: true));
      final centre = tester.getCenter(find.byType(ReelChrome));

      await tester.tapAt(centre);
      await tester.pump(kDoubleTapTimeout + const Duration(milliseconds: 50));
      expect(taps, 1);

      await tester.tapAt(centre);
      await tester.pump(const Duration(milliseconds: 50));
      await tester.tapAt(centre);
      await tester.pumpAndSettle();
      expect(doubleTaps, 1);

      await tester.longPressAt(centre);
      await tester.pumpAndSettle();
      expect(longPresses, 1);
      expect(changes, isEmpty);
    });

    testWidgets('pinching out leaves clean view when allowed', (tester) async {
      await tester.pumpWidget(chrome(clean: true));
      final centre = tester.getCenter(find.byType(ReelChrome));
      final a = await tester.startGesture(centre - const Offset(60, 0));
      final b = await tester.startGesture(
        centre + const Offset(60, 0),
        pointer: 2,
      );
      await a.moveTo(centre - const Offset(120, 0));
      await b.moveTo(centre + const Offset(120, 0));
      await a.up();
      await b.up();
      await tester.pumpAndSettle();
      expect(changes, [false]);
    });

    testWidgets('spreading two fingers outside clean view does nothing', (
      tester,
    ) async {
      await tester.pumpWidget(chrome(clean: false));
      final centre = tester.getCenter(find.byType(ReelChrome));
      final a = await tester.startGesture(centre - const Offset(60, 0));
      final b = await tester.startGesture(
        centre + const Offset(60, 0),
        pointer: 2,
      );
      await a.moveTo(centre - const Offset(120, 0));
      await b.moveTo(centre + const Offset(120, 0));
      await a.up();
      await b.up();
      await tester.pumpAndSettle();
      expect(changes, isEmpty);
    });

    testWidgets('the exit button is hidden and inert outside clean view', (
      tester,
    ) async {
      await tester.pumpWidget(chrome(clean: false));
      expect(_exit, findsNothing);
      expect(
        find.bySemanticsLabel('Show post details and buttons'),
        findsNothing,
      );
    });
  });
}
