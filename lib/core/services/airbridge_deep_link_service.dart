import 'package:flutter_pecha/core/analytics/entry_analytics.dart';
import 'package:flutter_pecha/core/config/router/launch_navigation.dart';
import 'package:flutter_pecha/core/deep_linking/deep_link_router.dart';
import 'package:flutter_pecha/core/deep_linking/space_entry_link.dart';
import 'package:flutter_pecha/core/utils/app_logger.dart';
import 'package:go_router/go_router.dart';

class AirbridgeDeepLinkService {
  AirbridgeDeepLinkService._();

  static final _logger = AppLogger('AirbridgeDeepLinkService');
  static GoRouter? _router;
  static Uri? _pendingUri;
  static EntryAnalytics? _analytics;
  static bool Function(SpaceEntryLink link)? _spaceEntryHandler;

  static void setRouter(GoRouter router) {
    _router = router;
    final pending = _pendingUri;
    if (pending == null) return;

    _pendingUri = null;
    _dispatch(pending);
  }

  static void setAnalytics(EntryAnalytics analytics) {
    _analytics = analytics;
  }

  /// Handles a space entry link (a space's landing page → its event) before
  /// the event opens. Returns true when the event page should replace the
  /// stack. Set before [setRouter], which dispatches a link stored during
  /// cold start.
  static void setSpaceEntryHandler(bool Function(SpaceEntryLink link) handler) {
    _spaceEntryHandler = handler;
  }

  static void storePendingDeepLink(String url) {
    final uri = Uri.tryParse(url);
    if (uri == null) {
      _logger.warning('Ignoring invalid Airbridge deep link: $url');
      return;
    }

    if (_router == null) {
      _pendingUri = uri;
      _logger.info('Router not ready, stored Airbridge deep link: $uri');
      return;
    }

    _dispatch(uri);
  }

  static void _dispatch(Uri uri) {
    final router = _router;
    if (router == null) return;

    if (!DeepLinkRouter.isAirbridgeLink(uri)) {
      _logger.debug('Ignoring non-Airbridge deep link callback: $uri');
      return;
    }

    // The router is registered, and links stored before that dispatched,
    // while the splash is still up; a link dispatched then would be
    // redirected to the splash and lost.
    runWhenOffSplash(router, () {
      final spaceEntry = SpaceEntryLink.fromUri(uri);
      final openAsBase =
          spaceEntry != null && (_spaceEntryHandler?.call(spaceEntry) ?? false);
      DeepLinkRouter.route(
        uri,
        router,
        source: 'airbridge',
        analytics: _analytics,
        openAsBase: openAsBase,
      );
    });
  }
}
