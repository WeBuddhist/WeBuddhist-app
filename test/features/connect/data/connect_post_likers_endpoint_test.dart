import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_pecha/core/config/protected_routes.dart';
import 'package:flutter_pecha/features/connect/data/datasource/connect_remote_datasource.dart';
import 'package:flutter_test/flutter_test.dart';

class _Adapter implements HttpClientAdapter {
  RequestOptions? request;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    request = options;
    return ResponseBody.fromString(
      jsonEncode({
        'likes': [
          {
            'user_id': 'u1',
            'first_name': 'Tenzin',
            'last_name': 'Dorje',
            'display_name': 'tenzin_d',
            'avatar_url': 'https://example.com/a.jpg',
            'created_at': '2026-12-02T06:00:00Z',
          },
        ],
        'skip': 20,
        'limit': 20,
        'total': 21,
      }),
      200,
      headers: {
        Headers.contentTypeHeader: [Headers.jsonContentType],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}

void main() {
  test('likers come from /likes/users, page by page', () async {
    final adapter = _Adapter();
    final dio = Dio(BaseOptions(baseUrl: 'https://example.com/api/v1'))
      ..httpClientAdapter = adapter;

    final page = await ConnectRemoteDatasource(
      dio: dio,
    ).fetchPostLikers(postId: 'p1', skip: 20);

    expect(adapter.request!.method, 'GET');
    expect(adapter.request!.path, '/groups/author/posts/p1/likes/users');
    expect(adapter.request!.queryParameters, {'skip': 20, 'limit': 20});
    expect(page.likers.single.user.displayName, 'tenzin_d');
    expect(page.hasMore, isFalse);
  });

  test('the likers list sends the token', () {
    expect(
      ProtectedRoutes.isProtected('/groups/author/posts/p1/likes/users'),
      isTrue,
    );
  });
}
