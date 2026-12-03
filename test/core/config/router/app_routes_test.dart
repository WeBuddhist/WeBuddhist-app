import 'package:flutter_pecha/core/config/router/app_routes.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('AppRoutes.isGuestAccessible', () {
    test('allows settings and its linked informational screens', () {
      expect(AppRoutes.isGuestAccessible('/home/settings'), isTrue);
      expect(AppRoutes.isGuestAccessible(AppRoutes.about), isTrue);
      expect(AppRoutes.isGuestAccessible(AppRoutes.legal), isTrue);
      expect(AppRoutes.isGuestAccessible(AppRoutes.termsOfService), isTrue);
      expect(AppRoutes.isGuestAccessible(AppRoutes.privacyPolicy), isTrue);
    });

    test('still blocks login-gated settings destinations', () {
      expect(AppRoutes.isGuestAccessible(AppRoutes.profile), isFalse);
      expect(AppRoutes.isGuestAccessible(AppRoutes.deleteAccount), isFalse);
    });

    test('blocks timers although they sit under /home', () {
      expect(AppRoutes.isGuestAccessible(AppRoutes.timers), isFalse);
      expect(AppRoutes.isGuestAccessible('${AppRoutes.timers}/new'), isFalse);
      expect(AppRoutes.isGuestAccessible('/home/timersx'), isTrue);
      expect(AppRoutes.isGuestAccessible(AppRoutes.calendar), isTrue);
    });

    test('group chat is not guest-accessible', () {
      expect(AppRoutes.isGuestAccessible('/groups/abc/chat'), isFalse);
      expect(
        AppRoutes.isGuestAccessible(AppRoutes.groupChatPath('abc')),
        isFalse,
      );
    });
  });

  group('AppRoutes.groupProfilePath', () {
    test('is the bare space path without options', () {
      expect(AppRoutes.groupProfilePath('g1'), '/home/group/g1');
    });

    test('names where the space was opened from', () {
      expect(
        AppRoutes.groupProfilePath('g1', source: 'search'),
        '/home/group/g1?from=search',
      );
    });

    test('keeps the prayer list flag next to the source', () {
      expect(
        AppRoutes.groupProfilePath('g1', openPrayerRequests: true),
        '/home/group/g1?prayers=1',
      );
      expect(
        AppRoutes.groupProfilePath(
          'g1',
          openPrayerRequests: true,
          source: 'push',
        ),
        '/home/group/g1?prayers=1&from=push',
      );
    });

    test('the source is read back from the route query', () {
      final uri = Uri.parse(
        AppRoutes.groupProfilePath('g1', source: 'deep_link'),
      );
      expect(uri.path, '/home/group/g1');
      expect(uri.queryParameters[AppRoutes.groupSourceQuery], 'deep_link');
    });
  });
}
