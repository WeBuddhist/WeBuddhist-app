import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_pecha/core/network/interceptors/retry_interceptor.dart';
import 'package:flutter_pecha/features/group_profile/domain/entities/group_member_role.dart';
import 'package:flutter_pecha/features/practice/data/datasource/space_chant_book_admin_remote_datasource.dart';
import 'package:flutter_pecha/features/practice/data/repositories/space_chant_book_admin_repository.dart';
import 'package:flutter_test/flutter_test.dart';

class _FakeAdapter implements HttpClientAdapter {
  _FakeAdapter(this._onFetch);

  final Future<ResponseBody> Function(RequestOptions options) _onFetch;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) => _onFetch(options);

  @override
  void close({bool force = false}) {}
}

ResponseBody _json(Object data, {int status = 200}) {
  return ResponseBody.fromString(
    jsonEncode(data),
    status,
    headers: {
      Headers.contentTypeHeader: [Headers.jsonContentType],
    },
  );
}

/// The repository over a real datasource whose HTTP is [onFetch], and the
/// requests it made.
(SpaceChantBookAdminRepository, List<RequestOptions>) _repository(
  Future<ResponseBody> Function(RequestOptions) onFetch,
) {
  final requests = <RequestOptions>[];
  final dio = Dio(BaseOptions(baseUrl: 'https://api.test'));
  dio.httpClientAdapter = _FakeAdapter((options) {
    requests.add(options);
    return onFetch(options);
  });
  return (
    SpaceChantBookAdminRepository(
      remoteDatasource: SpaceChantBookAdminRemoteDatasource(dio: dio),
    ),
    requests,
  );
}

Map<String, dynamic> _space(String id, String? role) => {
  'id': id,
  'metadata': {'title': 'Space $id'},
  'avatar_url': 'https://img.test/$id.webp',
  'my_role': role,
};

Map<String, dynamic> _asset(String id) => {
  'id': id,
  'group_id': 's1',
  'asset_type': 'AUDIO',
  'title': 'Refuge',
  'file_name': 'refuge.mp3',
  'asset_url': 'https://cdn/$id.mp3',
  'duration_ms': 151000,
  'created_at': '2026-11-30T08:00:00',
};

void main() {
  group('GroupMemberRole.canCreateContent', () {
    test('owners, admins and authors, not viewers', () {
      expect(GroupMemberRole.canCreateContent('OWNER'), isTrue);
      expect(GroupMemberRole.canCreateContent('admin'), isTrue);
      expect(GroupMemberRole.canCreateContent('AUTHOR'), isTrue);
      expect(GroupMemberRole.canCreateContent('VIEWER'), isFalse);
      expect(GroupMemberRole.canCreateContent(null), isFalse);
    });
  });

  test(
    'editable spaces keep roles that create content, across pages',
    () async {
      final (repository, requests) = _repository((options) async {
        final skip = options.queryParameters['skip'] as int;
        return _json({
          'spaces':
              skip == 0
                  ? [_space('a', 'OWNER'), _space('b', 'VIEWER')]
                  : [_space('c', 'AUTHOR'), _space('d', null)],
          'skip': skip,
          'limit': 2,
          'total': 4,
        });
      });

      final result = await repository.getEditableSpaces(
        language: 'bo',
        pageSize: 2,
      );

      final spaces = result.getOrElse((_) => throw StateError('failed'));
      expect(spaces.map((s) => s.id), ['a', 'c']);
      expect(spaces.first.name, 'Space a');
      expect(spaces.first.canChangeVisibility, isTrue);
      expect(spaces.last.canChangeVisibility, isFalse);
      expect(requests.first.uri.path, '/v2/spaces');
      expect(requests.first.uri.queryParameters, {
        'view': 'manage',
        'language': 'bo',
        'skip': '0',
        'limit': '2',
      });
      expect(requests.map((r) => r.queryParameters['skip']), [0, 2]);
    },
  );

  test('a user with no Studio author has no editable spaces', () async {
    final (repository, requests) = _repository(
      (_) async => _json({'detail': 'Invalid token'}, status: 401),
    );

    final result = await repository.getEditableSpaces(language: 'en');

    expect(result.getOrElse((_) => throw StateError('failed')), isEmpty);
    expect(requests.single.extra[RetryInterceptor.noAuthRefreshKey], isTrue);
  });

  test('lists a space\'s recordings', () async {
    final (repository, requests) = _repository(
      (_) async => _json({
        'assets': [_asset('a1')],
        'skip': 0,
        'limit': 50,
        'total': 1,
      }),
    );

    final result = await repository.getAudio(spaceId: 's1', search: ' ref ');

    final page = result.getOrElse((_) => throw StateError('failed'));
    expect(page.assets.single.url, 'https://cdn/a1.mp3');
    expect(page.assets.single.durationMs, 151000);
    expect(page.hasMore, isFalse);
    expect(requests.single.uri.path, '/cms/author/groups/s1/assets');
    expect(requests.single.uri.queryParameters, {
      'asset_type': 'AUDIO',
      'skip': '0',
      'limit': '50',
      'search': 'ref',
    });
  });

  test('uploads as AUDIO, with title and duration, never retried', () async {
    final dir = await Directory.systemTemp.createTemp('space_audio_test');
    addTearDown(() => dir.delete(recursive: true));
    final file = File('${dir.path}/refuge.mp3')..writeAsBytesSync([1, 2, 3]);
    final (repository, requests) = _repository(
      (_) async => _json(_asset('a1'), status: 201),
    );

    final result = await repository.uploadAudio(
      spaceId: 's1',
      file: file,
      title: ' Refuge ',
      durationMs: 151000,
    );

    expect(result.isRight(), isTrue);
    final request = requests.single;
    expect(
      (request.method, request.uri.path),
      ('POST', '/cms/author/groups/s1/assets'),
    );
    expect(request.extra[RetryInterceptor.noRetryKey], isTrue);
    final form = request.data as FormData;
    expect(Map.fromEntries(form.fields), {
      'asset_type': 'AUDIO',
      'title': 'Refuge',
      'duration_ms': '151000',
    });
    expect(form.files.single.value.filename, 'refuge.mp3');
  });

  test('renames with a trimmed title', () async {
    final (repository, requests) = _repository(
      (_) async => _json(_asset('a1')),
    );

    await repository.renameAudio(spaceId: 's1', assetId: 'a1', title: ' New ');

    expect(
      (requests.single.method, requests.single.uri.path),
      ('PATCH', '/cms/author/groups/s1/assets/a1'),
    );
    expect(requests.single.data, {'title': 'New'});
  });

  test('a recording still offered by chants fails with its usages', () async {
    final (repository, _) = _repository(
      (_) async => _json({
        'detail': 'Asset is in use',
        'usages': [
          {
            'collection_id': 'c1',
            'collection_name': 'Refuge book',
            'item_id': 'i1',
            'text_title': 'Refuge',
          },
        ],
      }, status: 409),
    );

    final result = await repository.deleteAudio(spaceId: 's1', assetId: 'a1');

    final failure = result.getLeft().toNullable();
    expect(failure, isA<SpaceAudioInUseFailure>());
    final usage = (failure! as SpaceAudioInUseFailure).usages.single;
    expect(usage.collectionName, 'Refuge book');
    expect(usage.textTitle, 'Refuge');
  });

  test('force delete sends force=true', () async {
    final (repository, requests) = _repository(
      (_) async => ResponseBody.fromString('', 204),
    );

    final result = await repository.deleteAudio(
      spaceId: 's1',
      assetId: 'a1',
      force: true,
    );

    expect(result.isRight(), isTrue);
    expect(requests.single.method, 'DELETE');
    expect(requests.single.uri.queryParameters, {'force': 'true'});
  });
}
