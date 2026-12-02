import 'dart:convert';

import 'package:flutter_pecha/core/analytics/analytics_events.dart';
import 'package:flutter_pecha/core/analytics/app_open_analytics.dart';
import 'package:flutter_pecha/features/group_profile/presentation/utils/group_event_analytics.dart';
import 'package:flutter_pecha/features/group_profile/presentation/utils/group_event_live_watch_store.dart';
import 'package:flutter_pecha/features/group_profile/presentation/widgets/group_event_live_player.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:youtube_player_flutter/youtube_player_flutter.dart';

import '../../../../core/analytics/recording_analytics_service.dart';

/// Advances only while running, so the tracker's start/stop calls decide.
class _FakeStopwatch implements Stopwatch {
  @override
  Duration elapsed = Duration.zero;

  @override
  bool isRunning = false;

  void advance(Duration by) {
    if (isRunning) elapsed += by;
  }

  @override
  void start() => isRunning = true;

  @override
  void stop() => isRunning = false;

  @override
  void reset() => elapsed = Duration.zero;

  @override
  int get elapsedMicroseconds => elapsed.inMicroseconds;

  @override
  int get elapsedMilliseconds => elapsed.inMilliseconds;

  @override
  int get elapsedTicks => elapsed.inMicroseconds;

  @override
  int get frequency => Duration.microsecondsPerSecond;
}

class _MemoryStore implements AppOpenStore {
  final Map<String, Object> values = {};

  @override
  Future<String?> getString(String key) async => values[key] as String?;

  @override
  Future<bool?> getBool(String key) async => values[key] as bool?;

  @override
  Future<void> setString(String key, String value) async => values[key] = value;

  @override
  Future<void> setBool(String key, bool value) async => values[key] = value;

  @override
  Future<void> remove(String key) async => values.remove(key);

  /// The session saved for recovery, as written; null when there is none.
  Map<String, dynamic>? get pending {
    final raw = values[GroupEventLiveWatchStore.key] as String?;
    return raw == null ? null : jsonDecode(raw) as Map<String, dynamic>;
  }
}

void main() {
  late RecordingAnalyticsService service;
  late _FakeStopwatch clock;
  late GroupEventLivePlaybackTracker tracker;

  setUp(() {
    service = RecordingAnalyticsService();
    clock = _FakeStopwatch();
    tracker = GroupEventLivePlaybackTracker(
      analytics: GroupEventAnalytics(service),
      eventId: 'e1',
      groupId: 'g1',
      clock: clock,
    );
  });

  test('opened fires once, on the first play', () {
    tracker.onPlayerState(PlayerState.buffering);
    expect(service.events, isEmpty);

    tracker.onPlayerState(PlayerState.playing);
    tracker.onPlayerState(PlayerState.paused);
    tracker.onPlayerState(PlayerState.playing);

    expect(service.eventNames, [AnalyticsEvents.groupEventLiveOpened]);
    expect(service.events.single.properties, {
      'event_id': 'e1',
      'group_id': 'g1',
      'media': 'video',
    });
  });

  test('ended on dispose reports only the whole seconds spent playing', () {
    tracker.onPlayerState(PlayerState.playing);
    clock.advance(const Duration(seconds: 5));
    tracker.onPlayerState(PlayerState.buffering);
    clock.advance(const Duration(seconds: 10));
    tracker.onPlayerState(PlayerState.playing);
    clock.advance(const Duration(milliseconds: 3500));
    tracker.end();
    tracker.end();

    expect(service.eventNames, [
      AnalyticsEvents.groupEventLiveOpened,
      AnalyticsEvents.groupEventLiveEnded,
    ]);
    expect(service.events.last.properties, {
      'event_id': 'e1',
      'group_id': 'g1',
      'duration_s': 8,
      'media': 'video',
    });
  });

  test('locked-screen listening keeps counting', () {
    tracker.onPlayerState(PlayerState.playing);
    clock.advance(const Duration(seconds: 2));
    clock.advance(const Duration(seconds: 30));
    tracker.onPlayerState(PlayerState.paused);
    clock.advance(const Duration(seconds: 5));
    tracker.end();

    expect(service.events.last.properties['duration_s'], 32);
  });

  test('the stream ending reports once; dispose adds nothing', () {
    tracker.onPlayerState(PlayerState.playing);
    clock.advance(const Duration(seconds: 4));
    tracker.onPlayerState(PlayerState.ended);
    clock.advance(const Duration(seconds: 4));
    tracker.end();

    expect(service.eventNames, [
      AnalyticsEvents.groupEventLiveOpened,
      AnalyticsEvents.groupEventLiveEnded,
    ]);
    expect(service.events.last.properties['duration_s'], 4);
  });

  test('playback after the stream ended is a new session', () {
    tracker.onPlayerState(PlayerState.playing);
    clock.advance(const Duration(seconds: 4));
    tracker.onPlayerState(PlayerState.ended);
    tracker.onPlayerState(PlayerState.playing);
    clock.advance(const Duration(seconds: 6));
    tracker.end();

    expect(service.eventNames, [
      AnalyticsEvents.groupEventLiveOpened,
      AnalyticsEvents.groupEventLiveEnded,
      AnalyticsEvents.groupEventLiveOpened,
      AnalyticsEvents.groupEventLiveEnded,
    ]);
    expect(service.events.last.properties['duration_s'], 6);
  });

  test('a player that never played reports nothing', () {
    tracker.onPlayerState(PlayerState.buffering);
    tracker.end();

    expect(service.events, isEmpty);
  });

  group('language and media', () {
    GroupEventLivePlaybackTracker trackerWith({
      String? language,
      bool audioOnly = false,
    }) {
      return GroupEventLivePlaybackTracker(
        analytics: GroupEventAnalytics(service),
        eventId: 'e1',
        groupId: 'g1',
        language: language,
        audioOnly: audioOnly,
        clock: clock,
      );
    }

    test('both events carry the stream language and the mode', () {
      final tracker = trackerWith(language: 'bo', audioOnly: true);
      tracker.onPlayerState(PlayerState.playing);
      clock.advance(const Duration(seconds: 3));
      tracker.end();

      expect(service.events.first.properties, {
        'event_id': 'e1',
        'group_id': 'g1',
        'language': 'bo',
        'media': 'audio',
      });
      expect(service.events.last.properties, {
        'event_id': 'e1',
        'group_id': 'g1',
        'duration_s': 3,
        'language': 'bo',
        'media': 'audio',
      });
    });

    test('changing the mode while it plays ends as mixed', () {
      final tracker = trackerWith();
      tracker.onPlayerState(PlayerState.playing);
      tracker.setAudioOnly(true);
      tracker.end();

      expect(service.events.first.properties['media'], 'video');
      expect(service.events.last.properties['media'], 'mixed');
    });

    test('a mode picked before it plays is not a change', () {
      final tracker = trackerWith();
      tracker.setAudioOnly(true);
      tracker.onPlayerState(PlayerState.playing);
      tracker.end();

      expect(service.events.first.properties['media'], 'audio');
      expect(service.events.last.properties['media'], 'audio');
    });

    test('a mode changed and changed back while paused is not mixed', () {
      final tracker = trackerWith();
      tracker.onPlayerState(PlayerState.playing);
      tracker.onPlayerState(PlayerState.paused);
      tracker.setAudioOnly(true);
      tracker.setAudioOnly(false);
      tracker.onPlayerState(PlayerState.playing);
      tracker.end();

      expect(service.events.last.properties['media'], 'video');
    });

    test('a mode picked while paused counts once it plays', () {
      final tracker = trackerWith();
      tracker.onPlayerState(PlayerState.playing);
      tracker.onPlayerState(PlayerState.paused);
      tracker.setAudioOnly(true);
      tracker.onPlayerState(PlayerState.playing);
      tracker.end();

      expect(service.events.last.properties['media'], 'mixed');
    });

    test('a mode picked while paused that never plays is not counted', () {
      final tracker = trackerWith();
      tracker.onPlayerState(PlayerState.playing);
      tracker.onPlayerState(PlayerState.paused);
      tracker.setAudioOnly(true);
      tracker.end();

      expect(service.events.last.properties['media'], 'video');
    });

    test('a new session after the stream ended starts unmixed', () {
      final tracker = trackerWith();
      tracker.onPlayerState(PlayerState.playing);
      tracker.setAudioOnly(true);
      tracker.onPlayerState(PlayerState.ended);
      tracker.onPlayerState(PlayerState.playing);
      tracker.end();

      expect(service.events[1].properties['media'], 'mixed');
      expect(service.events[2].properties['media'], 'audio');
      expect(service.events[3].properties['media'], 'audio');
    });
  });

  group('saved for a killed app', () {
    const every = Duration(milliseconds: 20);
    const aFewTicks = Duration(milliseconds: 90);
    late _MemoryStore memory;
    late DateTime now;
    late GroupEventLivePlaybackTracker tracker;

    setUp(() {
      memory = _MemoryStore();
      now = DateTime.utc(2026, 12, 2, 6);
      tracker = GroupEventLivePlaybackTracker(
        analytics: GroupEventAnalytics(service),
        eventId: 'e1',
        groupId: 'g1',
        language: 'en',
        store: GroupEventLiveWatchStore(memory),
        checkpointEvery: every,
        clock: clock,
        now: () => now,
      );
    });

    // Stops the save timer of a test that left its session open.
    tearDown(() => tracker.end());

    test('nothing is saved before the stream plays', () async {
      tracker.onPlayerState(PlayerState.buffering);
      await Future<void>.delayed(aFewTicks);

      expect(memory.pending, isNull);
    });

    test('the session is saved as soon as it opens', () async {
      tracker.onPlayerState(PlayerState.playing);
      await pumpEventQueue();

      expect(memory.pending, {
        'event_id': 'e1',
        'group_id': 'g1',
        'language': 'en',
        'media': 'video',
        'duration_s': 0,
        'saved_at': now.millisecondsSinceEpoch,
      });
    });

    test('the time played is saved again as it grows', () async {
      tracker.onPlayerState(PlayerState.playing);
      clock.advance(const Duration(seconds: 40));
      await Future<void>.delayed(aFewTicks);

      expect(memory.pending?['duration_s'], 40);
    });

    test('a paused stream keeps the moment it last played', () async {
      tracker.onPlayerState(PlayerState.playing);
      clock.advance(const Duration(seconds: 10));
      await Future<void>.delayed(aFewTicks);
      final lastPlayed = now;

      tracker.onPlayerState(PlayerState.paused);
      now = now.add(const Duration(hours: 1));
      await Future<void>.delayed(aFewTicks);

      expect(memory.pending?['duration_s'], 10);
      expect(memory.pending?['saved_at'], lastPlayed.millisecondsSinceEpoch);
    });

    test('a pause is saved at the moment the stream stops', () async {
      tracker.onPlayerState(PlayerState.playing);
      clock.advance(const Duration(seconds: 7));
      now = now.add(const Duration(seconds: 7));
      final stoppedAt = now;
      tracker.onPlayerState(PlayerState.paused);
      now = now.add(const Duration(hours: 1));
      await Future<void>.delayed(aFewTicks);

      expect(memory.pending?['duration_s'], 7);
      expect(memory.pending?['saved_at'], stoppedAt.millisecondsSinceEpoch);
    });

    test('a mode picked while paused is not saved', () async {
      tracker.onPlayerState(PlayerState.playing);
      tracker.onPlayerState(PlayerState.paused);
      tracker.setAudioOnly(true);
      await Future<void>.delayed(aFewTicks);

      expect(memory.pending?['media'], 'video');
    });

    test('a mode change is saved at once', () async {
      tracker.onPlayerState(PlayerState.playing);
      tracker.setAudioOnly(true);
      await pumpEventQueue();

      expect(memory.pending?['media'], 'mixed');
    });

    test('a reported session leaves nothing to recover', () async {
      tracker.onPlayerState(PlayerState.playing);
      clock.advance(const Duration(seconds: 5));
      tracker.end();
      await Future<void>.delayed(aFewTicks);

      expect(service.eventNames, [
        AnalyticsEvents.groupEventLiveOpened,
        AnalyticsEvents.groupEventLiveEnded,
      ]);
      expect(memory.pending, isNull);
    });
  });
}
