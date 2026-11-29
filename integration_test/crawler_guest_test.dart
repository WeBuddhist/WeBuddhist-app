// Crawler, as a guest: visits the four tabs and the screens a guest can open,
// and taps every enabled tappable on each (see support/crawler.dart). Fails on
// exceptions and layout overflows; prints a coverage table (REPORT: lines,
// collected into report.md by ci/scripts/e2e.sh).
//
// A signed-in crawl (Chats, Groups, Mala, Profile...) is a separate file once
// the test account and a Firebase test phone number exist (issue #1196).

import 'dart:async';

import 'package:flutter_pecha/core/config/router/app_router.dart';
import 'package:flutter_pecha/core/config/router/app_routes.dart';
import 'package:flutter_pecha/features/home/presentation/screens/main_navigation_screen.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/crawler.dart';
import 'support/harness.dart';

/// Screens a guest can open from the tabs, by route (see
/// AppRoutes.guestAccessibleRoutes). Opened through the router rather than
/// by tapping through menus, so a renamed menu item doesn't break the crawl.
/// Left out: routes that need an object passed in (plan preview, reader),
/// login-only screens (Timers, Mala, Profile: AppRoutes.guestBlockedRoutes),
/// and Delete account.
const guestScreens = <String, String>{
  'Settings': '/home/settings',
  'About': AppRoutes.about,
  'Legal': AppRoutes.legal,
  'Terms of service': AppRoutes.termsOfService,
  'Privacy policy': AppRoutes.privacyPolicy,
  'Notification settings': AppRoutes.notifications,
  'Practice explore': AppRoutes.practice,
  'My practices': AppRoutes.practiceMyPractices,
  'Bookmarks': '/practice/bookmarks',
  'Poems': '/home/poems',
  'Community feed': '/home/community-feed',
  'Group events': '/home/group-events',
  'Calendar': AppRoutes.calendar,
};

void main() {
  initBinding();

  testWidgets('crawl every screen as a guest', (tester) async {
    // The coverage table, even when a screen fails part-way.
    addTearDown(printCrawlReport);
    final container = await launchApp(tester);
    final router = container.read(appRouterProvider);

    await tapIt(tester, find.text('Explore as a guest'), settle: 3);
    final bottomBar = find.byType(MainNavigationBottomBar);
    await waitFor(tester, bottomBar, timeout: 30, reason: 'main tabs');
    await wait(tester, 3);

    Future<void> tab(String name) async {
      if (router.routerDelegate.currentConfiguration.uri.path !=
          AppRoutes.home) {
        router.go(AppRoutes.home);
        await wait(tester, 1.5);
      }
      await tapIt(
        tester,
        find.descendant(of: bottomBar, matching: find.text(name)),
        settle: 2.5,
      );
    }

    for (final name in ['Home', 'Practice', 'Connect', 'Me']) {
      await tab(name);
      await shot('crawl-tab-$name');
      await crawlScreen(tester, name, restore: () => tab(name));
    }

    for (final MapEntry(key: name, value: path) in guestScreens.entries) {
      // Opens [path] over Home, as a tap from a tab would. Also puts the
      // screen back when a tap closed it (its back arrow) or went elsewhere.
      Future<void> open() async {
        if (router.routerDelegate.currentConfiguration.uri.path == path) {
          return;
        }
        router.go(AppRoutes.home);
        await wait(tester, 1);
        unawaited(router.push(path));
        await wait(tester, 2.5);
      }

      await open();
      await shot('crawl-screen-$name');
      await crawlScreen(tester, name, restore: open, maxTaps: 30);
      router.go(AppRoutes.home);
      await wait(tester, 1);
    }

    final errors = [
      for (final r in crawlReports)
        for (final t in r.taps.where((t) => t.outcome == 'error'))
          '${r.screen}: ${t.label}: ${t.detail}',
    ];
    expect(errors, isEmpty, reason: 'taps that threw or overflowed');
  }, timeout: const Timeout(Duration(minutes: 30)));
}
