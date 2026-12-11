import 'package:flutter_pecha/env.dart';

/// API configuration for the app.
///
/// Provides centralized API configuration including base URLs,
/// timeouts, and other HTTP client settings.
class ApiConfig {
  const ApiConfig({
    required this.baseUrl,
    this.connectTimeout = const Duration(seconds: 30),
    this.receiveTimeout = const Duration(seconds: 30),
    this.sendTimeout = const Duration(seconds: 30),
  });

  /// Base URL for all API requests
  final String baseUrl;

  /// Timeout for establishing a connection
  final Duration connectTimeout;

  /// Timeout for receiving data
  final Duration receiveTimeout;

  /// Timeout for sending data
  final Duration sendTimeout;

  /// Current API config (from environment)
  static ApiConfig get current => ApiConfig(
    baseUrl: Env.apiBaseUrl,
    connectTimeout: Env.apiTimeout,
    receiveTimeout: Env.apiTimeout,
    sendTimeout: Env.apiTimeout,
  );

  /// API endpoint paths
  static const String usersPath = '/users';
  static const String userInfoPath = '/users/info';
  static const String userMePath = '/users/me';
  static const String plansPath = '/plans';
  static const String tasksPath = '/tasks';

  /// Prefix for v2 paths on the main client. The base URL ends in `/api/v1`
  /// and Dio normalizes dot segments, so `'$v2Prefix/spaces'` is sent to
  /// `/api/v2/spaces` while interceptors still see a relative path to match
  /// against `ProtectedRoutes`.
  static const String v2Prefix = '/../v2';
  static const String spacesV2Path = '$v2Prefix/spaces';

  /// v2 practices feed of spaces (v1's `/author/groups/practices`), one
  /// space's with `space_id`. Keys say `space` where v1's said `group`.
  static const String spacePracticesV2Path = '$v2Prefix/spaces/practices';

  /// v2 public posts-and-events feed of spaces; Home's feed for guests.
  static const String spacesFeedV2Path = '$v2Prefix/spaces/feed';

  /// v2 personalised home feed (`GET /feed`), cursor-paged; members only.
  static const String feedV2Path = '$v2Prefix/feed';

  /// v2 mantra routes: `/{id}/images` lists a mantra's deity images.
  static const String mantrasV2Path = '$v2Prefix/mantras';

  /// v2 bead skins (`GET /mala-skins`).
  static const String malaSkinsV2Path = '$v2Prefix/mala-skins';

  /// v2 chat: the rooms inbox and mark-read, where unread is counted per
  /// message type (`unread: {"TEXT": n, "PRAYER": n}`).
  static const String chatV2Path = '$v2Prefix/chat';

  /// v2 prayer intentions (`GET /intentions`), narrowed by `event` or
  /// `space` query to what that room offers.
  static const String intentionsV2Path = '$v2Prefix/intentions';

  /// v2 per-user mantra routes: `/{id}/appearance` holds the user's deity
  /// image and bead skin for that mantra.
  static const String userMantrasV2Path = '$v2Prefix/users/me/mantras';

  /// v2 chant books (`/chant-collections`). Personal and space books share
  /// these routes; the backend tells them apart by id and `owner_type`.
  static const String chantCollectionsV2Path = '$v2Prefix/chant-collections';

  /// v2 accumulation list. With `owner_type=platform` it is the preset
  /// catalogue, and with the token each row carries the user's `last_used_at`.
  static const String accumulationsV2Path = '$v2Prefix/accumulations';

  /// v2 media upload (`POST /media/uploads`, v1's `/cms/media/upload`):
  /// returns the uploaded image's `key`.
  static const String mediaUploadsV2Path = '$v2Prefix/media/uploads';

  /// v2 per-space push settings (`/{space_id}`), v1's
  /// `/users/me/notification-preferences/groups/{group_id}`.
  static const String spaceNotificationPreferencesV2Path =
      '$v2Prefix/users/me/notification-preferences/spaces';

  /// v2 events: list, detail and participants. Responses say `space_*` where
  /// v1 says `group_*`, and the list filters by `space_id`. `/events/today`
  /// and the recitation routes have no v2 version and stay on v1.
  static const String eventsV2Path = '$v2Prefix/events';

  /// v2 posts (`/posts`, `/posts/{id}/likes|saved|shares|comments|reports|
  /// not-interested`, `/posts/events`). Reels are posts with `format=REEL`
  /// (WeBuddhist-Backend RFC #1313); the Learn tab reads them here.
  static const String postsV2Path = '$v2Prefix/posts';

  /// v2 Learn feed (`GET /feed/reels?tab=for_you|following`), cursor-paged.
  static const String reelsFeedV2Path = '$v2Prefix/feed/reels';

  /// v2 comment routes (`DELETE /comments/{id}`, `/comments/{id}/reports`).
  static const String commentsV2Path = '$v2Prefix/comments';

  /// v2 reels the user saved, newest save first, cursor-paged.
  static const String savedReelsV2Path = '$v2Prefix/users/me/saved-reels';

  /// Full URL for a given path
  String urlFor(String path) => '$baseUrl$path';
}
