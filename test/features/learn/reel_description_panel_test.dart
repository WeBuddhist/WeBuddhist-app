import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_pecha/core/l10n/generated/app_localizations.dart';
import 'package:flutter_pecha/features/learn/data/datasource/reels_remote_datasource.dart';
import 'package:flutter_pecha/features/learn/domain/entities/reel.dart';
import 'package:flutter_pecha/features/learn/presentation/providers/reel_events.dart';
import 'package:flutter_pecha/features/learn/presentation/providers/reels_providers.dart';
import 'package:flutter_pecha/features/learn/presentation/screens/learn_screen.dart';
import 'package:flutter_pecha/features/learn/presentation/widgets/reel_carousel_page.dart';
import 'package:flutter_pecha/features/learn/presentation/widgets/reel_chrome.dart';
import 'package:flutter_pecha/features/learn/presentation/widgets/reel_description_panel.dart';
import 'package:flutter_pecha/features/learn/presentation/widgets/reel_post_info.dart';
import 'package:flutter_pecha/features/learn/presentation/widgets/reel_progress_bar.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

const _caption =
    'Letting go of the breath\n'
    'A short teaching on watching the breath without holding on to it, '
    'given at the evening sitting. More at https://webuddhist.com/learn.';

Reel _reel({String id = 'r1', String caption = _caption, int images = 1}) =>
    Reel(
      id: id,
      type: ReelType.carousel,
      space: const ReelSpace(id: 's1', name: "Karma's practice"),
      caption: caption,
      language: 'EN',
      publishedAt: DateTime(2026, 8, 2, 12),
      images: [
        for (var i = 0; i < images; i++)
          ReelImage(url: 'https://x/$i.webp', width: 9, height: 16),
      ],
      counts: const ReelCounts(likes: 1200, comments: 3),
      viewer: const ReelViewer(),
    );

ReelHandlers _handlers({void Function()? onJoin}) => ReelHandlers(
  onToggleLike: (_) {},
  onDoubleTapLike: (_) => true,
  onComments: (_) {},
  onToggleSave: (_) {},
  onShare: (_) {},
  onMore: (_) {},
  onOpenSpace: (_) {},
  onJoin: (_) => onJoin?.call(),
  onFullTeaching: (_) {},
);

Widget _app(Widget child, {bool reducedMotion = false}) => MaterialApp(
  locale: const Locale('en'),
  localizationsDelegates: AppLocalizations.localizationsDelegates,
  supportedLocales: AppLocalizations.supportedLocales,
  home: Builder(
    builder:
        (context) => MediaQuery(
          data: MediaQuery.of(
            context,
          ).copyWith(disableAnimations: reducedMotion),
          child: Scaffold(body: child),
        ),
  ),
);

/// A reel page with plain media, inside a host that records what it's told.
Widget _page(
  List<bool> told, {
  Reel? reel,
  bool reducedMotion = false,
  bool active = true,
  void Function()? onJoin,
  Widget? progress,
}) => _app(
  ReelDescriptionHost(
    onChanged: told.add,
    child: ReelChrome(
      reel: reel ?? _reel(),
      handlers: _handlers(onJoin: onJoin),
      active: active,
      media: const _CountingMedia(key: ValueKey('media')),
      progress: progress,
    ),
  ),
  reducedMotion: reducedMotion,
);

Finder get _panel => find.byType(ReelDescriptionPanel);

/// Plain media that counts how often it is mounted.
class _CountingMedia extends StatefulWidget {
  const _CountingMedia({super.key});

  static int mounts = 0;

  @override
  State<_CountingMedia> createState() => _CountingMediaState();
}

class _CountingMediaState extends State<_CountingMedia> {
  @override
  void initState() {
    super.initState();
    _CountingMedia.mounts++;
  }

  @override
  Widget build(BuildContext context) =>
      const ColoredBox(color: Colors.teal, child: SizedBox.expand());
}

Future<void> _open(WidgetTester tester) async {
  await tester.tap(find.byType(ReelCaption));
  await tester.pumpAndSettle();
  expect(_panel, findsOneWidget);
}

Future<ProviderContainer> _pumpFeed(WidgetTester tester) async {
  SharedPreferences.setMockInitialValues({});
  final remote = _TwoReels();
  await tester.pumpWidget(
    ProviderScope(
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
      child: const MaterialApp(
        locale: Locale('en'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: LearnScreen(),
      ),
    ),
  );
  await tester.pumpAndSettle();
  final container = ProviderScope.containerOf(
    tester.element(find.byType(LearnScreen)),
  );
  return container;
}

void main() {
  group('caption', () {
    testWidgets('a long caption is one line ending in "… more"', (
      tester,
    ) async {
      await tester.pumpWidget(_page([]));

      final caption = find.byType(ReelCaption);
      final line = tester.widget<Text>(
        find.descendant(of: caption, matching: find.text(_caption)),
      );
      expect(line.maxLines, 1);
      expect(line.overflow, TextOverflow.ellipsis);
      expect(
        find.descendant(of: caption, matching: find.text(' more')),
        findsOneWidget,
      );
      // One line tall: the caption style's 20pt line.
      expect(tester.getSize(caption).height, 20);
    });

    testWidgets('a caption that fits shows no "more"', (tester) async {
      await tester.pumpWidget(_page([], reel: _reel(caption: 'Breathe')));
      expect(find.text('Breathe'), findsOneWidget);
      expect(find.text(' more'), findsNothing);
    });
  });

  group('description panel', () {
    testWidgets('tapping the caption opens it with the whole caption, the '
        'space and the stats', (tester) async {
      final told = <bool>[];
      var joined = 0;
      await tester.pumpWidget(_page(told, onJoin: () => joined++));
      expect(_panel, findsNothing);
      final fullHeight = tester.getSize(find.byKey(const ValueKey('media')));

      await tester.tap(find.byType(ReelCaption));
      await tester.pumpAndSettle();

      expect(_panel, findsOneWidget);
      expect(told, [true]);
      // The first line is the title; the whole caption follows, links and
      // all.
      expect(
        find.descendant(
          of: _panel,
          matching: find.text('Letting go of the breath'),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: _panel,
          matching: find.textContaining(
            'given at the evening sitting',
            findRichText: true,
          ),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(of: _panel, matching: find.text("Karma's practice")),
        findsOneWidget,
      );
      expect(
        find.descendant(of: _panel, matching: find.text('1.2K')),
        findsOneWidget,
      );
      expect(find.text('Likes'), findsOneWidget);
      expect(find.text('Aug 2'), findsOneWidget);
      expect(find.text('2026'), findsOneWidget);

      // The media shrank into the top, keeping its shape.
      final media = tester.getRect(find.byKey(const ValueKey('media')));
      expect(media.height, lessThan(fullHeight.height * 0.5));
      expect(
        media.width / media.height,
        closeTo(fullHeight.width / fullHeight.height, 0.01),
      );
      final panelTop = tester.getTopLeft(_panel).dy;
      expect(media.bottom, lessThanOrEqualTo(panelTop + 0.5));

      // Join in the panel reaches the feed's handler.
      await tester.tap(
        find.descendant(of: _panel, matching: find.text('Join')),
      );
      expect(joined, 1);
    });

    testWidgets('the X closes it and the media grows back', (tester) async {
      final told = <bool>[];
      await tester.pumpWidget(_page(told));
      final full = tester.getRect(find.byKey(const ValueKey('media')));

      await tester.tap(find.byType(ReelCaption));
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Close description'));
      await tester.pumpAndSettle();

      expect(_panel, findsNothing);
      expect(told, [true, false]);
      expect(tester.getRect(find.byKey(const ValueKey('media'))), full);
    });

    testWidgets('a tap on the shrunken media closes it', (tester) async {
      final told = <bool>[];
      await tester.pumpWidget(_page(told));
      await tester.tap(find.byType(ReelCaption));
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const ValueKey('reel-description-scrim')));
      await tester.pumpAndSettle();

      expect(_panel, findsNothing);
      expect(told, [true, false]);
    });

    testWidgets(
      'dragging the panel down closes it; a short drag springs back',
      (tester) async {
        final told = <bool>[];
        await tester.pumpWidget(_page(told));
        await tester.tap(find.byType(ReelCaption));
        await tester.pumpAndSettle();

        final title = find.text('Letting go of the breath');
        await tester.drag(title, const Offset(0, 40));
        await tester.pumpAndSettle();
        expect(_panel, findsOneWidget);
        expect(told, [true]);

        await tester.drag(title, const Offset(0, 400));
        await tester.pumpAndSettle();
        expect(_panel, findsNothing);
        expect(told, [true, false]);
      },
    );

    testWidgets('with reduced motion it opens and closes at once', (
      tester,
    ) async {
      await tester.pumpWidget(_page([], reducedMotion: true));
      await tester.tap(find.byType(ReelCaption));
      await tester.pump();
      await tester.pump();
      expect(_panel, findsOneWidget);
      expect(tester.hasRunningAnimations, isFalse);

      await tester.tap(find.byTooltip('Close description'));
      await tester.pump();
      expect(_panel, findsNothing);
    });
  });

  group('regressions', () {
    testWidgets('opening and closing never remounts the media', (tester) async {
      _CountingMedia.mounts = 0;
      await tester.pumpWidget(_page([]));
      expect(_CountingMedia.mounts, 1);

      await _open(tester);
      await tester.tap(find.byTooltip('Close description'));
      await tester.pumpAndSettle();
      expect(_panel, findsNothing);
      expect(_CountingMedia.mounts, 1);
    });

    testWidgets('a carousel keeps its slide when the panel opens and closes', (
      tester,
    ) async {
      final queue = ReelEventsQueue((_) async {});
      await tester.pumpWidget(
        _app(
          ReelCarouselPage(
            reel: _reel(images: 4),
            active: true,
            visible: true,
            autoAdvance: false,
            handlers: _handlers(),
            events: queue,
            onFinished: () {},
          ),
        ),
      );
      for (var i = 0; i < 2; i++) {
        await tester.fling(find.byType(PageView), const Offset(-300, 0), 1500);
        await tester.pumpAndSettle();
      }
      expect(find.text('3/4'), findsOneWidget);
      final pager = tester.state(find.byType(PageView));
      double page() =>
          tester.widget<PageView>(find.byType(PageView)).controller!.page!;
      expect(page(), 2);

      await _open(tester);
      expect(tester.state(find.byType(PageView)), same(pager));
      expect(page(), 2);

      await tester.tap(find.byTooltip('Close description'));
      await tester.pumpAndSettle();
      expect(tester.state(find.byType(PageView)), same(pager));
      expect(page(), 2);
      expect(find.text('3/4'), findsOneWidget);

      await tester.pumpWidget(const SizedBox());
      queue.dispose();
    });

    testWidgets('dragged all the way down and back up, the feed stays held', (
      tester,
    ) async {
      final told = <bool>[];
      await tester.pumpWidget(_page(told));
      await _open(tester);

      final title = find.text('Letting go of the breath');
      final gesture = await tester.startGesture(tester.getCenter(title));
      for (var i = 0; i < 10; i++) {
        await gesture.moveBy(const Offset(0, 80));
        await tester.pump();
      }
      // Fully down, finger still on the glass.
      expect(told, [true]);
      for (var i = 0; i < 10; i++) {
        await gesture.moveBy(const Offset(0, -80));
        await tester.pump();
      }
      await gesture.up();
      await tester.pumpAndSettle();
      expect(_panel, findsOneWidget);
      expect(told, [true]);
    });

    testWidgets('dragged all the way down and let go, the feed is freed', (
      tester,
    ) async {
      final told = <bool>[];
      await tester.pumpWidget(_page(told));
      await _open(tester);

      final gesture = await tester.startGesture(
        tester.getCenter(find.text('Letting go of the breath')),
      );
      for (var i = 0; i < 10; i++) {
        await gesture.moveBy(const Offset(0, 80));
        await tester.pump(const Duration(milliseconds: 100));
      }
      await gesture.up();
      await tester.pumpAndSettle();
      expect(_panel, findsNothing);
      expect(told, [true, false]);
    });

    testWidgets('the panel closes when its reel stops being the active one', (
      tester,
    ) async {
      final told = <bool>[];
      await tester.pumpWidget(_page(told));
      await _open(tester);

      await tester.pumpWidget(_page(told, active: false));
      await tester.pumpAndSettle();
      expect(_panel, findsNothing);
      expect(told, [true, false]);
    });

    testWidgets('a short caption still pulls down to close from its body', (
      tester,
    ) async {
      final told = <bool>[];
      await tester.pumpWidget(_page(told, reel: _reel(caption: 'Breathe')));
      await _open(tester);

      // The body text, not the title.
      final body = find.descendant(of: _panel, matching: find.text('Breathe'));
      await tester.drag(body.last, const Offset(0, 400));
      await tester.pumpAndSettle();
      expect(_panel, findsNothing);
      expect(told, [true, false]);
    });

    testWidgets('the X takes focus and is the only close for screen readers', (
      tester,
    ) async {
      final semantics = tester.ensureSemantics();
      await tester.pumpWidget(_page([]));
      await _open(tester);

      expect(
        FocusManager.instance.primaryFocus?.context
            ?.findAncestorWidgetOfExactType<IconButton>(),
        isNotNull,
      );
      // The X says it; the scrim over the media is left out.
      expect(
        tester.getSemantics(find.byType(IconButton)).tooltip,
        'Close description',
      );
      expect(find.bySemanticsLabel('Close description'), findsNothing);
      semantics.dispose();
    });

    testWidgets('the caption takes taps in a 44pt band', (tester) async {
      await tester.pumpWidget(_page([]));
      final caption = tester.getRect(find.byType(ReelCaption));
      expect(caption.height, 20);
      await tester.tapAt(caption.topLeft + const Offset(40, -10));
      await tester.pumpAndSettle();
      expect(_panel, findsOneWidget);
    });

    testWidgets('on a video, the seek strip under the caption lets the tap '
        'through', (tester) async {
      var scrubs = 0;
      await tester.pumpWidget(
        _page(
          [],
          progress: ReelProgressBar(
            position: const Duration(seconds: 5),
            duration: const Duration(seconds: 30),
            expanded: false,
            onScrubStart: () => scrubs++,
            onScrub: (_) {},
            onScrubEnd: (_) {},
          ),
        ),
      );
      final caption = tester.getRect(find.byType(ReelCaption));
      final strip = tester.getRect(find.byType(ReelProgressBar));
      expect(strip.overlaps(caption), isTrue, reason: 'the case under test');

      await tester.tapAt(caption.centerLeft + const Offset(20, 0));
      await tester.pumpAndSettle();
      expect(_panel, findsOneWidget);
      expect(scrubs, 0);
    });

    testWidgets('a caption starting with a blank line shows its text', (
      tester,
    ) async {
      await tester.pumpWidget(_page([], reel: _reel(caption: '\n\nBreathe')));
      expect(find.text('Breathe'), findsOneWidget);
    });
  });

  testWidgets('while the description is open the feed does not page', (
    tester,
  ) async {
    final container = await _pumpFeed(tester);
    int current() =>
        container.read(reelFeedProvider(ReelFeedTab.forYou)).currentIndex;
    expect(current(), 0);

    await tester.tap(find.byType(ReelCaption).first);
    await tester.pumpAndSettle();
    expect(_panel, findsOneWidget);

    // A swipe up on the shrunken reel stays on it.
    await tester.fling(
      find.byKey(const ValueKey('reel-description-scrim')),
      const Offset(0, -300),
      2000,
    );
    await tester.pumpAndSettle();
    expect(current(), 0);
    expect(_panel, findsOneWidget);

    // Closed, the feed pages again.
    await tester.tap(find.byTooltip('Close description'));
    await tester.pumpAndSettle();
    await tester.fling(
      find.byType(PageView).first,
      const Offset(0, -400),
      2000,
    );
    await tester.pumpAndSettle();
    expect(current(), 1);

    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('a feed jump closes the panel and frees the feed', (
    tester,
  ) async {
    final container = await _pumpFeed(tester);
    final notifier = container.read(
      reelFeedProvider(ReelFeedTab.forYou).notifier,
    );
    await tester.tap(find.byType(ReelCaption).first);
    await tester.pumpAndSettle();
    expect(_panel, findsOneWidget);

    // As a refresh after signing in does: the feed moves to another reel
    // while the panel is open on this one.
    notifier.setCurrentIndex(1);
    await tester.pumpAndSettle();
    expect(_panel, findsNothing);

    // Tabs are back and the feed pages again.
    final tabs = tester.widget<AnimatedOpacity>(
      find.ancestor(
        of: find.text('For you'),
        matching: find.byType(AnimatedOpacity),
      ),
    );
    expect(tabs.opacity, 1);
    await tester.fling(find.byType(PageView).first, const Offset(0, 400), 2000);
    await tester.pumpAndSettle();
    expect(
      container.read(reelFeedProvider(ReelFeedTab.forYou)).currentIndex,
      0,
    );

    await tester.pumpWidget(const SizedBox());
  });
}

class _TwoReels extends ReelsRemoteDatasource {
  _TwoReels() : super(dio: Dio());

  @override
  Future<ReelFeedPage> fetchFeed({
    required ReelFeedTab tab,
    String? cursor,
    int limit = 10,
    String? startPostId,
    List<String>? languages,
    String? translationLanguage,
  }) async => ReelFeedPage(reels: [_reel(id: 'r1'), _reel(id: 'r2')]);

  @override
  Future<void> sendEvents(List<ReelEvent> events) async {}
}
