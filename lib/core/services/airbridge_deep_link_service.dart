import 'package:flutter/foundation.dart';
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

  /// Opens the app link an Airbridge web link (`*.airbridge.io`,
  /// `*.abr.ge`, `join.webuddhist.com`) carries in its `deeplink_url`, as the
  /// OS hands it to the app. The Airbridge SDK gets the same link only after
  /// asking Airbridge's server, which can take long enough on a poor network
  /// that it never arrives; when it does, [_dispatch] skips it as a repeat.
  /// Returns false when [uri] carries no such link.
  static bool openCarriedDeepLink(Uri uri) {
    final carried = carriedDeepLink(uri);
    if (carried == null) return false;
    _logger.info('Opening the deep link an Airbridge web link carries');
    storePendingDeepLink(carried.toString());
    return true;
  }

  /// The `webuddhist://` link in [uri]'s `deeplink_url`, when [uri] is an
  /// Airbridge web link with one.
  static Uri? carriedDeepLink(Uri uri) {
    final scheme = uri.scheme.toLowerCase();
    if (scheme != 'https' && scheme != 'http') return null;
    if (!DeepLinkRouter.isAirbridgeLink(uri)) return null;
    final raw = uri.queryParameters['deeplink_url'];
    final carried = raw == null ? null : Uri.tryParse(raw);
    if (carried == null || carried.scheme.toLowerCase() != 'webuddhist') {
      return null;
    }
    return carried;
  }

  /// How long a link that opened is not opened again: the same link can
  /// come from the web link itself and, later, from the Airbridge SDK.
  static const sameLinkWindow = Duration(minutes: 2);

  @visibleForTesting
  static DateTime Function() clock = DateTime.now;

  static String? _lastOpenedKey;
  static DateTime? _lastOpenedAt;

  @visibleForTesting
  static void resetForTesting() {
    _router = null;
    _pendingUri = null;
    _lastOpenedKey = null;
    _lastOpenedAt = null;
    clock = DateTime.now;
  }

  /// [uri] without the parameters Airbridge adds for its own tracking, so
  /// the web link's copy and the SDK's compare equal.
  static String _sameLinkKey(Uri uri) {
    final params = [
      for (final entry in uri.queryParameters.entries)
        if (!_isTrackingParam(entry.key)) '${entry.key}=${entry.value}',
    ]..sort();
    return '${uri.scheme.toLowerCase()}://${uri.host.toLowerCase()}'
        '${uri.path}?${params.join('&')}';
  }

  static bool _isTrackingParam(String key) =>
      key.startsWith('airbridge') ||
      const {
        'tracking_template_id',
        'ad_type',
        'deeplink_url',
        'https_deeplink',
      }.contains(key);

  static void _dispatch(Uri uri) {
    final router = _router;
    if (router == null) return;

    if (!DeepLinkRouter.isAirbridgeLink(uri)) {
      _logger.debug('Ignoring non-Airbridge deep link callback: $uri');
      return;
    }

    final key = _sameLinkKey(uri);
    final now = clock();
    final lastAt = _lastOpenedAt;
    if (key == _lastOpenedKey &&
        lastAt != null &&
        now.difference(lastAt) < sameLinkWindow) {
      _logger.debug('Skipping a deep link that just opened: $uri');
      return;
    }
    _lastOpenedKey = key;
    _lastOpenedAt = now;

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
