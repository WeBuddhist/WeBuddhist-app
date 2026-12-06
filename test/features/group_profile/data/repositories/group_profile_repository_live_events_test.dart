import 'package:dio/dio.dart';
import 'package:flutter_pecha/features/group_profile/data/datasource/group_profile_remote_datasource.dart';
import 'package:flutter_pecha/features/group_profile/data/models/group_event_model.dart';
import 'package:flutter_pecha/features/group_profile/data/repositories/group_profile_repository_impl.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:timezone/data/latest.dart' as tz;

import '../../../../helpers/fake_screen_cache_store.dart';

/// Serves [total] of today's events in pages, thin as v2 sends them; only
/// [liveIds] are inside their daily window at 10:00 UTC. Details come from
/// [details] (a missing id fails).
class _PagedRemote extends GroupProfileRemoteDatasource {
  _PagedRemote({
    required this.total,
    required this.liveIds,
    this.details = const {},
  }) : super(dio: Dio());

  final int total;
  final Set<String> liveIds;
  final Map<String, Map<String, dynamic>> details;
  final List<int> skips = [];
  final List<String> detailIds = [];

  Map<String, dynamic> _thin(int i) => {
    'id': 'e$i',
    'timezone': 'UTC',
    'start_time': liveIds.contains('e$i') ? '09:00' : '18:00',
    'end_time': liveIds.contains('e$i') ? '11:00' : '20:00',
  };

  @override
  Future<GroupEventsPageModel> fetchLiveEvents({
    required String language,
    int skip = 0,
    int limit = 100,
  }) async {
    skips.add(skip);
    final end = (skip + limit).clamp(0, total);
    return GroupEventsPageModel(
      events: [
        for (var i = skip; i < end; i++) GroupEventModel.fromJson(_thin(i)),
      ],
      total: total,
      skip: skip,
      limit: limit,
    );
  }

  @override
  Future<GroupEventModel> fetchGroupEventDetail(
    String eventId, {
    required String language,
  }) async {
    detailIds.add(eventId);
    final json = details[eventId];
    if (json == null) throw Exception('offline');
    return GroupEventModel.fromJson(json);
  }
}

Map<String, dynamic> _detail(String id, {int participants = 0}) => {
  'id': id,
  'space_id': 'space-$id',
  'space_name': 'Space $id',
  'space_tradition': {'id': 't', 'code': 'pali', 'name': 'Theravada'},
  'participant_count': participants,
  'timezone': 'UTC',
  'start_time': '09:00',
  'end_time': '11:00',
};

void main() {
  setUpAll(tz.initializeTimeZones);

  final now = DateTime.utc(2026, 12, 5, 10);

  GroupProfileRepositoryImpl repositoryOf(_PagedRemote remote) =>
      GroupProfileRepositoryImpl(remote: remote, store: FakeScreenCacheStore());

  test(
    'reads later pages, so a live event past the first page is kept',
    () async {
      final remote = _PagedRemote(
        total: 250,
        liveIds: {'e3', 'e230'},
        details: {'e3': _detail('e3'), 'e230': _detail('e230')},
      );

      final result = await repositoryOf(
        remote,
      ).getLiveEvents(language: 'en', now: now);

      expect(remote.skips, [0, 100, 200]);
      expect(result.getOrElse((_) => []).map((e) => e.id), ['e3', 'e230']);
    },
  );

  test('stops after five pages', () async {
    final remote = _PagedRemote(total: 10000, liveIds: {'e1'});

    await repositoryOf(remote).getLiveEvents(language: 'en', now: now);

    expect(remote.skips, [0, 100, 200, 300, 400]);
  });

  test(
    'reads the detail of live events only, for space and tradition',
    () async {
      final remote = _PagedRemote(
        total: 5,
        liveIds: {'e1', 'e4'},
        details: {
          'e1': _detail('e1', participants: 2),
          'e4': _detail('e4', participants: 9),
        },
      );

      final result = await repositoryOf(
        remote,
      ).getLiveEvents(language: 'en', now: now);
      final events = result.getOrElse((_) => []);

      expect(remote.detailIds..sort(), ['e1', 'e4']);
      // Ordered by participants, which only the detail has.
      expect(events.map((e) => e.id), ['e4', 'e1']);
      expect(events.first.groupId, 'space-e4');
      expect(events.first.groupName, 'Space e4');
      expect(events.first.traditionCode, 'pali');
    },
  );

  test('keeps the thin event when its detail fails', () async {
    final remote = _PagedRemote(total: 2, liveIds: {'e0'});

    final result = await repositoryOf(
      remote,
    ).getLiveEvents(language: 'en', now: now);
    final event = result.getOrElse((_) => []).single;

    expect(event.id, 'e0');
    expect(event.traditionCode, isNull);
  });
}
