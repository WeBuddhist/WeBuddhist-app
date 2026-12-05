import 'package:dio/dio.dart';
import 'package:flutter_pecha/features/group_profile/data/datasource/group_profile_remote_datasource.dart';
import 'package:flutter_pecha/features/group_profile/data/models/group_event_model.dart';
import 'package:flutter_pecha/features/group_profile/data/repositories/group_profile_repository_impl.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:timezone/data/latest.dart' as tz;

import '../../../../helpers/fake_screen_cache_store.dart';

/// Serves [total] date-matching events in pages; only [liveIds] are inside
/// their daily window at 10:00 UTC.
class _PagedRemote extends GroupProfileRemoteDatasource {
  _PagedRemote({required this.total, required this.liveIds})
    : super(dio: Dio());

  final int total;
  final Set<String> liveIds;
  final List<int> skips = [];

  @override
  Future<GroupEventsPageModel> fetchLiveEvents({
    required String language,
    int skip = 0,
    int limit = 100,
    DateTime? now,
  }) async {
    skips.add(skip);
    final end = (skip + limit).clamp(0, total);
    return GroupEventsPageModel(
      events: [
        for (var i = skip; i < end; i++)
          GroupEventModel(
            id: 'e$i',
            groupId: 'g$i',
            timezone: 'UTC',
            startTime: liveIds.contains('e$i') ? '09:00' : '18:00',
            endTime: liveIds.contains('e$i') ? '11:00' : '20:00',
          ),
      ],
      total: total,
      skip: skip,
      limit: limit,
    );
  }
}

void main() {
  setUpAll(tz.initializeTimeZones);

  final now = DateTime.utc(2026, 12, 5, 10);

  test(
    'reads later pages, so a live event past the first page is kept',
    () async {
      final remote = _PagedRemote(total: 250, liveIds: {'e3', 'e230'});
      final repository = GroupProfileRepositoryImpl(
        remote: remote,
        store: FakeScreenCacheStore(),
      );

      final result = await repository.getLiveEvents(language: 'en', now: now);

      expect(remote.skips, [0, 100, 200]);
      expect(result.getOrElse((_) => []).map((e) => e.id), ['e3', 'e230']);
    },
  );

  test('stops after five pages', () async {
    final remote = _PagedRemote(total: 10000, liveIds: {'e1'});
    final repository = GroupProfileRepositoryImpl(
      remote: remote,
      store: FakeScreenCacheStore(),
    );

    await repository.getLiveEvents(language: 'en', now: now);

    expect(remote.skips, [0, 100, 200, 300, 400]);
  });
}
