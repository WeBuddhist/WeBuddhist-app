import 'package:dio/dio.dart';
import 'package:flutter_pecha/features/connect/data/datasource/connect_remote_datasource.dart';
import 'package:flutter_test/flutter_test.dart';

/// Serves [ids] page by page as the joined-groups API does, recording each
/// request's skip and limit.
class _PagedRemote extends ConnectRemoteDatasource {
  _PagedRemote(this.ids, {int? total}) : _total = total, super(dio: Dio());

  final List<String> ids;
  final int? _total;
  final requests = <(int, int)>[];

  @override
  Future<Map<String, dynamic>> fetchMyGroupsJson({
    required String language,
    int skip = 0,
    int limit = 20,
  }) async {
    requests.add((skip, limit));
    final page = ids.skip(skip).take(limit);
    return {
      'groups': [
        for (final id in page) {'id': id, 'group_type': 'COMMUNITY'},
      ],
      'skip': skip,
      'limit': limit,
      'total': _total ?? ids.length,
    };
  }
}

List<String> _idsOf(Map<String, dynamic> json) => [
  for (final g in json['groups'] as List<dynamic>)
    (g as Map<String, dynamic>)['id'] as String,
];

void main() {
  test('reads every page into one', () async {
    final ids = [for (var i = 0; i < 250; i++) 'g$i'];
    final remote = _PagedRemote(ids);

    final json = await remote.fetchAllMyGroupsJson(language: 'en');

    expect(_idsOf(json), ids);
    expect(json['total'], 250);
    expect(json['skip'], 0);
    expect(remote.requests, [(0, 100), (100, 100), (200, 100)]);

    final page = ConnectRemoteDatasource.parseGroupsPage(
      json,
      skip: 0,
      limit: 100,
    );
    expect(page.groups, hasLength(250));
    expect(page.hasMore, isFalse);
  });

  test('one request when everything fits a page', () async {
    final remote = _PagedRemote(['a', 'b']);

    final json = await remote.fetchAllMyGroupsJson(language: 'en');

    expect(_idsOf(json), ['a', 'b']);
    expect(remote.requests, [(0, 100)]);
  });

  test('stops at an empty page even if total says more', () async {
    final remote = _PagedRemote(['a', 'b'], total: 500);

    final json = await remote.fetchAllMyGroupsJson(language: 'en');

    expect(_idsOf(json), ['a', 'b']);
    expect(json['total'], 2);
    expect(remote.requests, [(0, 100), (2, 100)]);
  });

  test('keeps one copy of a group a shifted page repeats', () async {
    final remote = _ShiftingRemote();

    final json = await remote.fetchAllMyGroupsJson(language: 'en');

    expect(_idsOf(json).toSet(), hasLength(_idsOf(json).length));
    expect(_idsOf(json), containsAll(['g0', 'g99', 'g100', 'g101']));
  });

  test('gives up after the page cap on a server that never ends', () async {
    final remote = _EndlessRemote();

    await remote.fetchAllMyGroupsJson(language: 'en');

    expect(remote.calls, 50);
  });
}

/// A group joined between the first and second page pushes `g99` onto the
/// second page too.
class _ShiftingRemote extends ConnectRemoteDatasource {
  _ShiftingRemote() : super(dio: Dio());

  @override
  Future<Map<String, dynamic>> fetchMyGroupsJson({
    required String language,
    int skip = 0,
    int limit = 20,
  }) async {
    final ids =
        skip == 0
            ? [for (var i = 0; i < 100; i++) 'g$i']
            : ['g99', 'g100', 'g101'];
    return {
      'groups': [
        for (final id in ids) {'id': id},
      ],
      'skip': skip,
      'limit': limit,
      'total': 102,
    };
  }
}

/// Always one more page.
class _EndlessRemote extends ConnectRemoteDatasource {
  _EndlessRemote() : super(dio: Dio());

  int calls = 0;

  @override
  Future<Map<String, dynamic>> fetchMyGroupsJson({
    required String language,
    int skip = 0,
    int limit = 20,
  }) async {
    calls++;
    return {
      'groups': [
        {'id': 'g$skip'},
      ],
      'skip': skip,
      'limit': limit,
      'total': 1 << 30,
    };
  }
}
