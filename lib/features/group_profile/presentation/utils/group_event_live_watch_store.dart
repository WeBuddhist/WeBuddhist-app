import 'dart:async';
import 'dart:convert';

import 'package:flutter/widgets.dart';
import 'package:flutter_pecha/core/analytics/app_open_analytics.dart';
import 'package:flutter_pecha/core/utils/app_logger.dart';
import 'package:flutter_pecha/features/group_profile/presentation/utils/group_event_analytics.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

final _logger = AppLogger('GroupEventLiveWatchStore');

/// A live stream session that started playing and has not yet been reported
/// as ended.
class PendingLiveSession {
  const PendingLiveSession({
    required this.eventId,
    required this.groupId,
    required this.language,
    required this.media,
    required this.durationSeconds,
    required this.savedAt,
  });

  final String eventId;
  final String groupId;
  final String? language;
  final GroupEventLiveMedia media;

  /// Time actually spent playing, as of [savedAt].
  final int durationSeconds;

  /// When the time played last moved.
  final DateTime savedAt;

  Map<String, Object?> toJson() => {
    'event_id': eventId,
    'group_id': groupId,
    if (language != null) 'language': language,
    'media': media.name,
    'duration_s': durationSeconds,
    'saved_at': savedAt.toUtc().millisecondsSinceEpoch,
  };

  /// Null when [json] is not a session this app wrote.
  static PendingLiveSession? fromJson(Object? json) {
    if (json is! Map) return null;
    final eventId = json['event_id'];
    final groupId = json['group_id'];
    final language = json['language'];
    final media = GroupEventLiveMedia.values.asNameMap()[json['media']];
    final durationSeconds = json['duration_s'];
    final savedAt = json['saved_at'];
    if (eventId is! String ||
        eventId.isEmpty ||
        groupId is! String ||
        media == null ||
        durationSeconds is! int ||
        durationSeconds < 0 ||
        savedAt is! int) {
      return null;
    }
    return PendingLiveSession(
      eventId: eventId,
      groupId: groupId,
      language: language is String ? language : null,
      media: media,
      durationSeconds: durationSeconds,
      savedAt: DateTime.fromMillisecondsSinceEpoch(savedAt, isUtc: true),
    );
  }
}

/// Keeps the time played of the stream that is on, on the phone, so a
/// session cut short by the app being killed can still be reported the next
/// time the app opens.
///
/// Every call waits for the one before it, so a save never lands after the
/// clear that ended its session. A failed read or write is only logged:
/// analytics never gets in the way of the stream.
class GroupEventLiveWatchStore {
  GroupEventLiveWatchStore(this._store);

  /// The same kind of store as app-open tracking, which logout and PostHog's
  /// reset do not clear.
  final AppOpenStore _store;

  static const String key = 'webuddhist.analytics.live_stream_pending';

  Future<void> _queue = Future.value();
  bool _savedThisRun = false;

  /// Notes how far the open session has got. Fire and forget.
  void save(PendingLiveSession session) {
    _savedThisRun = true;
    unawaited(
      _run(() => _store.setString(key, jsonEncode(session.toJson()))),
    );
  }

  /// The open session was reported; nothing is left to recover.
  void clear() {
    unawaited(_run(() => _store.remove(key)));
  }

  /// The session an earlier run left behind, taken out of the store.
  ///
  /// Null when there is none, or when this run already saved a session of
  /// its own: that one is still playing and reports itself.
  Future<PendingLiveSession?> takeLeftBehind() async {
    final savedBefore = _savedThisRun;
    PendingLiveSession? found;
    await _run(() async {
      if (savedBefore) return;
      final raw = await _store.getString(key);
      if (raw == null) return;
      // Removed before it is read, so a value that cannot be read is not
      // tried again at every start.
      await _store.remove(key);
      found = PendingLiveSession.fromJson(jsonDecode(raw));
    });
    return found;
  }

  Future<void> _run(Future<void> Function() task) {
    return _queue = _queue.then((_) async {
      try {
        await task();
      } catch (e) {
        _logger.warning('Live stream session store failed: $e');
      }
    });
  }
}

/// Reports the live stream session an earlier run left behind: the app was
/// killed while the stream played, so its `group_event_live_ended` never
/// went out.
///
/// Waits for the app to be shown to a person, like the other analytics: a
/// start with no screen (a media button, an iOS background launch) may never
/// get to send it.
class GroupEventLiveRecovery with WidgetsBindingObserver {
  GroupEventLiveRecovery({
    required GroupEventLiveWatchStore store,
    required GroupEventAnalytics analytics,
  }) : _store = store,
       _analytics = analytics;

  final GroupEventLiveWatchStore _store;
  final GroupEventAnalytics _analytics;
  bool _started = false;

  /// Starts listening, and counts an app that is already in the foreground.
  void attach([WidgetsBinding? binding]) {
    final WidgetsBinding b = binding ?? WidgetsBinding.instance;
    b.addObserver(this);
    final AppLifecycleState? state = b.lifecycleState;
    if (state != null) didChangeAppLifecycleState(state);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state != AppLifecycleState.resumed || _started) return;
    _started = true;
    unawaited(recover());
  }

  /// Sends the left-behind session, if there is one. Runs once from
  /// [attach]; public for tests.
  Future<void> recover() async {
    final session = await _store.takeLeftBehind();
    if (session == null) return;
    _analytics.eventLiveEnded(
      eventId: session.eventId,
      groupId: session.groupId,
      durationSeconds: session.durationSeconds,
      language: session.language,
      media: session.media,
      lastPlayedAt: session.savedAt,
    );
  }
}

final groupEventLiveWatchStoreProvider = Provider<GroupEventLiveWatchStore>((
  ref,
) {
  return GroupEventLiveWatchStore(SharedPreferencesAppOpenStore());
});

final groupEventLiveRecoveryProvider = Provider<GroupEventLiveRecovery>((ref) {
  return GroupEventLiveRecovery(
    store: ref.watch(groupEventLiveWatchStoreProvider),
    analytics: ref.watch(groupEventAnalyticsProvider),
  );
});
