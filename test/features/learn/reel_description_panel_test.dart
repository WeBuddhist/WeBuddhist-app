import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_pecha/core/l10n/generated/app_localizations.dart';
import 'package:flutter_pecha/features/learn/data/datasource/reels_remote_datasource.dart';
import 'package:flutter_pecha/features/learn/domain/entities/reel.dart';
import 'package:flutter_pecha/features/learn/presentation/providers/reels_providers.dart';
import 'package:flutter_pecha/features/learn/presentation/screens/learn_screen.dart';
import 'package:flutter_pecha/features/learn/presentation/widgets/reel_chrome.dart';
import 'package:flutter_pecha/features/learn/presentation/widgets/reel_description_panel.dart';
import 'package:flutter_pecha/features/learn/presentation/widgets/reel_post_info.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

const _caption =
    'Letting go of the breath\n'
    'A short teaching on watching the breath without holding on to it, '
    'given at the evening sitting. More at https://webuddhist.com/learn.';

Reel _reel({String id = 'r1', String caption = _caption}) => Reel(
  id: id,
  type: ReelType.carousel,
  space: const ReelSpace(id: 's1', name: "Karma's practice"),
  caption: caption,
  language: 'EN',
  publishedAt: DateTime(2026, 8, 2, 12),
  images: const [ReelImage(url: 'https://x/1.webp', width: 9, height: 16)],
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
  void Function()? onJoin,
}) => _app(
  ReelDescriptionHost(
    onChanged: told.add,
    child: ReelChrome(
      reel: reel ?? _reel(),
      handlers: _handlers(onJoin: onJoin),
      media: const ColoredBox(
        key: ValueKey('media'),
        color: Colors.teal,
        child: SizedBox.expand(),
      ),
    ),
  ),
  reducedMotion: reducedMotion,
);

Finder get _panel => find.byType(ReelDescriptionPanel);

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

    testWidgets('dragging the panel down closes it; a short drag springs back', (
      tester,
    ) async {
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
    });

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

  testWidgets('while the description is open the feed does not page', (
    tester,
  ) async {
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
  }) async =>
      ReelFeedPage(reels: [_reel(id: 'r1'), _reel(id: 'r2')]);

  @override
  Future<void> sendEvents(List<ReelEvent> events) async {}
}
