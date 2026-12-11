import 'package:flutter/material.dart';
import 'package:flutter_pecha/core/l10n/generated/app_localizations.dart';
import 'package:flutter_pecha/features/learn/domain/entities/reel.dart';
import 'package:flutter_pecha/features/learn/presentation/widgets/reel_chrome.dart';
import 'package:flutter_pecha/features/learn/presentation/widgets/reel_post_info.dart';
import 'package:flutter_pecha/features/learn/presentation/widgets/reel_rail.dart';
import 'package:flutter_test/flutter_test.dart';

const _source = ReelFullTeaching(
  type: ReelFullTeachingType.url,
  title: 'The Heart Sutra, full talk',
  url: 'https://example.org/talk',
);

Reel _reel({ReelFullTeaching? source}) => Reel(
  id: 'r1',
  type: ReelType.carousel,
  space: const ReelSpace(id: 's', name: "Karma's practice"),
  caption: 'A short teaching on emptiness.',
  language: 'EN',
  images: const [ReelImage(url: 'https://x/1.webp')],
  fullTeaching: source,
  counts: const ReelCounts(),
  viewer: const ReelViewer(),
);

Widget _app(Widget child, {TextScaler textScaler = TextScaler.noScaling}) =>
    MaterialApp(
      locale: const Locale('en'),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      builder:
          (context, app) => MediaQuery(
            // iPhone SE status bar.
            data: MediaQuery.of(context).copyWith(
              padding: const EdgeInsets.only(top: 20),
              textScaler: textScaler,
            ),
            child: app!,
          ),
      home: Scaffold(backgroundColor: Colors.black, body: child),
    );

ReelHandlers _handlers({void Function(Reel reel)? onFullTeaching}) =>
    ReelHandlers(
      onToggleLike: (_) {},
      onDoubleTapLike: (_) => true,
      onComments: (_) {},
      onToggleSave: (_) {},
      onShare: (_) {},
      onMore: (_) {},
      onOpenSpace: (_) {},
      onJoin: (_) {},
      onFullTeaching: onFullTeaching ?? (_) {},
    );

void main() {
  group('ReelRail Source action', () {
    Widget rail(Reel reel, {VoidCallback? onSource}) => _app(
      Align(
        alignment: Alignment.bottomRight,
        child: ReelRail(
          reel: reel,
          onLike: () {},
          onComments: () {},
          onSave: () {},
          onShare: () {},
          onSource: onSource ?? () {},
          onMore: () {},
        ),
      ),
    );

    testWidgets('shows after Share and before More when the reel has one', (
      tester,
    ) async {
      final semantics = tester.ensureSemantics();
      await tester.pumpWidget(rail(_reel(source: _source)));

      expect(find.text('Source'), findsOneWidget);
      expect(
        find.bySemanticsLabel('Source: The Heart Sutra, full talk'),
        findsOneWidget,
      );

      final share = tester.getCenter(find.text('Share')).dy;
      final source = tester.getCenter(find.text('Source')).dy;
      final more = tester.getCenter(find.bySemanticsLabel('More options')).dy;
      expect(source, greaterThan(share));
      expect(more, greaterThan(source));
      semantics.dispose();
    });

    testWidgets('is hidden when the reel has no source', (tester) async {
      await tester.pumpWidget(rail(_reel()));

      expect(find.text('Share'), findsOneWidget);
      expect(find.text('Source'), findsNothing);
    });

    testWidgets('tapping it calls the handler', (tester) async {
      var taps = 0;
      await tester.pumpWidget(
        rail(_reel(source: _source), onSource: () => taps++),
      );

      await tester.tap(find.text('Source'));
      expect(taps, 1);
    });
  });

  group('ReelChrome', () {
    Future<void> pumpChrome(
      WidgetTester tester,
      Reel reel, {
      void Function(Reel reel)? onFullTeaching,
      TextScaler textScaler = TextScaler.noScaling,
    }) async {
      // iPhone SE (375×667) less a nav bar as tall as the Figma one (86pt):
      // the smallest body the feed is drawn in.
      tester.view.physicalSize = const Size(375, 581);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        _app(
          ReelChrome(
            reel: reel,
            handlers: _handlers(onFullTeaching: onFullTeaching),
            media: const SizedBox.expand(),
          ),
          textScaler: textScaler,
        ),
      );
    }

    testWidgets('the post info no longer carries a Full teaching chip', (
      tester,
    ) async {
      await pumpChrome(tester, _reel(source: _source));

      final info = find.byType(ReelPostInfo);
      expect(
        find.descendant(of: info, matching: find.textContaining('Heart Sutra')),
        findsNothing,
      );
      expect(
        find.descendant(
          of: find.byType(ReelRail),
          matching: find.text('Source'),
        ),
        findsOneWidget,
      );
    });

    testWidgets('Source on the rail opens the source', (tester) async {
      Reel? opened;
      final reel = _reel(source: _source);
      await pumpChrome(tester, reel, onFullTeaching: (r) => opened = r);

      await tester.tap(find.text('Source'));
      expect(opened, same(reel));
    });

    for (final scale in [1.0, 1.3]) {
      testWidgets('on an iPhone SE the rail clears the tabs and the post info '
          '(text ×$scale)', (tester) async {
        await pumpChrome(
          tester,
          _reel(source: _source),
          textScaler: TextScaler.linear(scale),
        );

        final rail = tester.getRect(find.byType(ReelRail));
        final info = tester.getRect(find.byType(ReelPostInfo));
        // Status bar plus the Following / For you tabs.
        const tabsBottom = 20 + ReelChrome.topBarHeight;

        expect(rail.top, greaterThan(tabsBottom));
        expect(rail.right, lessThanOrEqualTo(375));
        // The icons, not the labels: the test font draws every glyph 1em
        // wide, so labels measure far wider here than on a phone.
        final icons = find.descendant(
          of: find.byType(ReelRail),
          matching: find.byType(Icon),
        );
        expect(icons, findsNWidgets(6));
        for (final icon in tester.widgetList<Icon>(icons)) {
          final rect = tester.getRect(find.byWidget(icon));
          expect(rect.overlaps(info), isFalse, reason: '${icon.icon}');
        }
        expect(tester.takeException(), isNull);
      });
    }
  });
}
