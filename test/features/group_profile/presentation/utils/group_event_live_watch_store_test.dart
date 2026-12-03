import 'package:flutter/widgets.dart';
import 'package:flutter_pecha/core/analytics/analytics_events.dart';
import 'package:flutter_pecha/core/analytics/app_open_analytics.dart';
import 'package:flutter_pecha/features/group_profile/presentation/utils/group_event_analytics.dart';
import 'package:flutter_pecha/features/group_profile/presentation/utils/group_event_live_watch_store.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../../core/analytics/recording_analytics_service.dart';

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
}

PendingLiveSession _session({int durationSeconds = 754}) {
  return PendingLiveSession(
    eventId: 'e1',
    groupId: 'g1',
    language: 'bo',
    media: GroupEventLiveMedia.audio,
    durationSeconds: durationSeconds,
    savedAt: DateTime.utc(2026, 12, 2, 6, 30),
  );
}

void main() {
  final binding = TestWidgetsFlutterBinding.ensureInitialized();

  late _MemoryStore memory;

  /// A store as the next start of the app would make it: same phone storage,
  /// nothing saved yet in this run.
  GroupEventLiveWatchStore nextRun() => GroupEventLiveWatchStore(memory);

  setUp(() => memory = _MemoryStore());

  group('GroupEventLiveWatchStore', () {
    test('the next run takes the session an earlier run saved', () async {
      nextRun().save(_session());
      await pumpEventQueue();

      final found = await nextRun().takeLeftBehind();

      expect(found?.eventId, 'e1');
      expect(found?.groupId, 'g1');
      expect(found?.language, 'bo');
      expect(found?.media, GroupEventLiveMedia.audio);
      expect(found?.durationSeconds, 754);
      expect(found?.savedAt, DateTime.utc(2026, 12, 2, 6, 30));
      expect(memory.values, isEmpty);
    });

    test('a session is taken only once', () async {
      nextRun().save(_session());
      await pumpEventQueue();

      expect(await nextRun().takeLeftBehind(), isNotNull);
      expect(await nextRun().takeLeftBehind(), isNull);
    });

    test('nothing saved means nothing to take', () async {
      expect(await nextRun().takeLeftBehind(), isNull);
    });

    test('a cleared session is not left behind', () async {
      final store = nextRun();
      store.save(_session());
      store.clear();
      await pumpEventQueue();

      expect(memory.values, isEmpty);
      expect(await nextRun().takeLeftBehind(), isNull);
    });

    test('a save made after a clear is kept', () async {
      final store = nextRun();
      store.save(_session(durationSeconds: 10));
      store.clear();
      store.save(_session(durationSeconds: 20));
      await pumpEventQueue();

      expect((await nextRun().takeLeftBehind())?.durationSeconds, 20);
    });

    test('the session this run is still playing is not taken', () async {
      final store = nextRun();
      store.save(_session());
      await pumpEventQueue();

      expect(await store.takeLeftBehind(), isNull);
      expect(memory.values, isNotEmpty);
    });

    test('an earlier session is taken before this run saves its own', () async {
      nextRun().save(_session(durationSeconds: 30));
      await pumpEventQueue();

      final store = nextRun();
      final taking = store.takeLeftBehind();
      store.save(_session(durationSeconds: 1));

      expect((await taking)?.durationSeconds, 30);
      await pumpEventQueue();
      expect((await nextRun().takeLeftBehind())?.durationSeconds, 1);
    });

    test('a value that cannot be read is dropped', () async {
      memory.values[GroupEventLiveWatchStore.key] = 'not json';
      expect(await nextRun().takeLeftBehind(), isNull);
      expect(memory.values, isEmpty);

      memory.values[GroupEventLiveWatchStore.key] = '{"event_id":"e1"}';
      expect(await nextRun().takeLeftBehind(), isNull);
      expect(memory.values, isEmpty);
    });
  });

  group('GroupEventLiveRecovery', () {
    late RecordingAnalyticsService service;

    GroupEventLiveRecovery recovery() {
      return GroupEventLiveRecovery(
        store: nextRun(),
        analytics: GroupEventAnalytics(service),
      );
    }

    setUp(() => service = RecordingAnalyticsService());

    test('a left-behind session is reported as a recovered end', () async {
      nextRun().save(_session());
      await pumpEventQueue();

      await recovery().recover();

      expect(service.eventNames, [AnalyticsEvents.groupEventLiveEnded]);
      expect(service.events.single.properties, {
        'event_id': 'e1',
        'group_id': 'g1',
        'duration_s': 754,
        'language': 'bo',
        'media': 'audio',
        'recovered': true,
        'last_played_at': '2026-12-02T06:30:00.000Z',
      });
      expect(memory.values, isEmpty);
    });

    test('nothing is sent when nothing was left behind', () async {
      await recovery().recover();

      expect(service.events, isEmpty);
    });

    test('it waits for the app to be shown, and reports once', () async {
      nextRun().save(_session());
      await pumpEventQueue();
      binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);

      recovery().attach(binding);
      await pumpEventQueue();
      expect(service.events, isEmpty);

      binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await pumpEventQueue();
      expect(service.eventNames, [AnalyticsEvents.groupEventLiveEnded]);

      // A later return to the app must not report a session of this run.
      nextRun().save(_session());
      await pumpEventQueue();
      binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
      binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await pumpEventQueue();
      expect(service.eventNames, [AnalyticsEvents.groupEventLiveEnded]);
    });
  });
}
