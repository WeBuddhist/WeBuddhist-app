import 'package:flutter/material.dart';
import 'package:flutter_pecha/core/deep_linking/app_links_deep_link_service.dart';
import 'package:flutter_pecha/core/services/airbridge_deep_link_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

import '../router/holding_router.dart';

/// The Airbridge web link a tap on the website's QR page opened, as iOS
/// handed it to the app.
final _webLink = Uri.parse(
  'https://webuddhist.airbridge.io/events/aca119ee-4fb8-4c50-a99d-982cb2d3da6d'
  '?space=2232d8ed-1ef7-406b-ab15-17c38a526649&lang=bo'
  '&airbridge_referrer=airbridge%3Dtrue%26app%3Dwebuddhist%26channel%3Dwebsite'
  '&tracking_template_id=01m910hy8806q1jdqqpcx57dyt&ad_type=click'
  '&deeplink_url=webuddhist%3A%2F%2Fevents%2Faca119ee-4fb8-4c50-a99d-982cb2d3da6d'
  '%3Fspace%3D2232d8ed-1ef7-406b-ab15-17c38a526649%26lang%3Dbo'
  '&https_deeplink=true',
);

const _eventId = 'aca119ee-4fb8-4c50-a99d-982cb2d3da6d';

GoRouter _eventRouter() => GoRouter(
  initialLocation: '/home',
  routes: [
    GoRoute(
      path: '/home',
      builder: (_, __) => const Text('home'),
      routes: [
        GoRoute(
          path: 'events/:eventId',
          builder:
              (_, state) => Text('event:${state.pathParameters['eventId']}'),
        ),
      ],
    ),
  ],
);

void main() {
  setUp(AirbridgeDeepLinkService.resetForTesting);
  tearDown(AirbridgeDeepLinkService.resetForTesting);

  testWidgets('a link that arrives while the splash holds opens after it', (
    tester,
  ) async {
    final hold = ValueNotifier(true);
    addTearDown(hold.dispose);
    final router = buildHoldingRouter(
      hold,
      routes: [
        GoRoute(path: '/practice', builder: (_, __) => const Text('practice')),
      ],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(MaterialApp.router(routerConfig: router));
    await tester.pumpAndSettle();

    AirbridgeDeepLinkService.setRouter(router);
    AirbridgeDeepLinkService.storePendingDeepLink('webuddhist://practice');
    await tester.pumpAndSettle();
    expect(find.text('splash'), findsOneWidget);

    hold.value = false;
    await tester.pumpAndSettle();
    expect(find.text('practice'), findsOneWidget);
  });

  group('the deep link an Airbridge web link carries', () {
    test('is read from its deeplink_url', () {
      final carried = AirbridgeDeepLinkService.carriedDeepLink(_webLink);
      expect(
        carried.toString(),
        'webuddhist://events/$_eventId'
        '?space=2232d8ed-1ef7-406b-ab15-17c38a526649&lang=bo',
      );
    });

    test('is none for other links', () {
      for (final link in [
        'https://webuddhist.airbridge.io/events/e1?lang=bo',
        'https://example.com/x?deeplink_url=webuddhist%3A%2F%2Fhome',
        'https://webuddhist.abr.ge/x?deeplink_url=https%3A%2F%2Fexample.com',
        'webuddhist://events/e1?deeplink_url=webuddhist%3A%2F%2Fhome',
      ]) {
        expect(
          AirbridgeDeepLinkService.carriedDeepLink(Uri.parse(link)),
          isNull,
          reason: link,
        );
      }
    });

    testWidgets('opens without waiting for the SDK, and only once', (
      tester,
    ) async {
      final router = _eventRouter();
      addTearDown(router.dispose);
      await tester.pumpWidget(MaterialApp.router(routerConfig: router));
      AirbridgeDeepLinkService.setRouter(router);

      expect(AirbridgeDeepLinkService.openCarriedDeepLink(_webLink), isTrue);
      await tester.pumpAndSettle();
      expect(find.text('event:$_eventId'), findsOneWidget);

      // The SDK's copy of the same link, with its tracking added.
      AirbridgeDeepLinkService.storePendingDeepLink(
        'webuddhist://events/$_eventId'
        '?space=2232d8ed-1ef7-406b-ab15-17c38a526649&lang=bo'
        '&airbridge_referrer=airbridge%3Dtrue',
      );
      await tester.pumpAndSettle();
      expect(find.text('event:$_eventId', skipOffstage: false), findsOneWidget);
    });

    testWidgets('a second tap opens again; each SDK copy is skipped', (
      tester,
    ) async {
      var now = DateTime(2026, 12, 7, 12);
      AirbridgeDeepLinkService.clock = () => now;
      final router = _eventRouter();
      addTearDown(router.dispose);
      await tester.pumpWidget(MaterialApp.router(routerConfig: router));
      AirbridgeDeepLinkService.setRouter(router);
      const sdkCopy =
          'webuddhist://events/$_eventId'
          '?space=2232d8ed-1ef7-406b-ab15-17c38a526649&lang=bo'
          '&airbridge_referrer=airbridge%3Dtrue';

      AirbridgeDeepLinkService.openCarriedDeepLink(_webLink);
      await tester.pumpAndSettle();
      now = now.add(const Duration(seconds: 20));
      // Backed out and tapped the website's button again.
      AirbridgeDeepLinkService.openCarriedDeepLink(_webLink);
      await tester.pumpAndSettle();
      now = now.add(const Duration(seconds: 5));
      AirbridgeDeepLinkService.storePendingDeepLink(sdkCopy);
      AirbridgeDeepLinkService.storePendingDeepLink(sdkCopy);
      await tester.pumpAndSettle();

      expect(
        find.text('event:$_eventId', skipOffstage: false),
        findsNWidgets(2),
      );
    });

    testWidgets('opens again once the window has passed', (tester) async {
      var now = DateTime(2026, 12, 7, 12);
      AirbridgeDeepLinkService.clock = () => now;
      final router = _eventRouter();
      addTearDown(router.dispose);
      await tester.pumpWidget(MaterialApp.router(routerConfig: router));
      AirbridgeDeepLinkService.setRouter(router);

      AirbridgeDeepLinkService.openCarriedDeepLink(_webLink);
      await tester.pumpAndSettle();
      now = now.add(AirbridgeDeepLinkService.sameLinkWindow);
      AirbridgeDeepLinkService.openCarriedDeepLink(_webLink);
      await tester.pumpAndSettle();

      expect(
        find.text('event:$_eventId', skipOffstage: false),
        findsNWidgets(2),
      );
    });

    testWidgets('opens when the OS hands the web link to the app', (
      tester,
    ) async {
      final router = _eventRouter();
      addTearDown(router.dispose);
      await tester.pumpWidget(MaterialApp.router(routerConfig: router));
      AirbridgeDeepLinkService.setRouter(router);

      AppLinksDeepLinkService.instance.handleLinkForTesting(_webLink);
      await tester.pumpAndSettle();

      expect(find.text('event:$_eventId'), findsOneWidget);
    });
  });
}
