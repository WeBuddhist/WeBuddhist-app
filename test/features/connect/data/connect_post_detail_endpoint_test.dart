import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_pecha/core/config/protected_routes.dart';
import 'package:flutter_pecha/core/error/exceptions.dart';
import 'package:flutter_pecha/features/connect/data/datasource/connect_remote_datasource.dart';
import 'package:flutter_test/flutter_test.dart';

class _Adapter implements HttpClientAdapter {
  _Adapter(this.body, {this.status = 200});

  final Map<String, dynamic> body;
  final int status;
  RequestOptions? request;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    request = options;
    return ResponseBody.fromString(
      jsonEncode(body),
      status,
      headers: {
        Headers.contentTypeHeader: [Headers.jsonContentType],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}

/// A `GroupPostDTO` as the API serves it.
const _post = <String, dynamic>{
  'id': 'p1',
  'group_id': 'g1',
  'group_name': 'Sera Monastery',
  'group_avatar_url': 'https://example.com/avatar.jpg',
  'caption': 'Morning prayers',
  'original_caption': 'Morning prayers',
  'status': 'PUBLISHED',
  'published_at': '2026-12-08T06:00:00Z',
  'media': [
    {
      'id': 'm2',
      'media_type': 'IMAGE',
      'url': 'https://example.com/2.jpg',
      'display_order': 1,
    },
    {
      'id': 'm1',
      'media_type': 'IMAGE',
      'url': 'https://example.com/1.jpg',
      'display_order': 0,
    },
  ],
  'links': [
    {'id': 'l1', 'type': 'WEB', 'url': 'https://example.com', 'label': 'More'},
  ],
  'creator_name': 'Tenzin',
  'creator_image_url': null,
  'like_count': 4,
  'comment_count': 2,
  'share_count': 1,
  'created_at': '2026-12-08T05:00:00Z',
  'updated_at': null,
  'liked_by_me': true,
};

ConnectRemoteDatasource _datasource(_Adapter adapter) {
  final dio = Dio(BaseOptions(baseUrl: 'https://example.com/api/v1'))
    ..httpClientAdapter = adapter;
  return ConnectRemoteDatasource(dio: dio);
}

void main() {
  test('one post comes from /groups/author/posts/{id}', () async {
    final adapter = _Adapter(_post);

    final post = await _datasource(
      adapter,
    ).fetchPost(postId: 'p1', translationLanguage: 'BO');

    expect(adapter.request!.method, 'GET');
    expect(adapter.request!.path, '/groups/author/posts/p1');
    expect(adapter.request!.queryParameters, {'translation_language': 'BO'});
    expect(post.id, 'p1');
    expect(post.groupId, 'g1');
    expect(post.groupName, 'Sera Monastery');
    expect(post.caption, 'Morning prayers');
    expect(post.media.map((m) => m.id), ['m1', 'm2']);
    expect(post.links.single.url, 'https://example.com');
    expect(post.likeCount, 4);
    expect(post.commentCount, 2);
    expect(post.likedByMe, isTrue);
  });

  test('no language asked: the query is left out', () async {
    final adapter = _Adapter(_post);

    await _datasource(adapter).fetchPost(postId: 'p1');

    expect(adapter.request!.queryParameters, isEmpty);
  });

  test('a post with only the required fields still parses', () async {
    final adapter = _Adapter({
      'id': 'p1',
      'group_id': 'g1',
      'group_name': null,
      'caption': null,
      'status': 'PUBLISHED',
      'published_at': '2026-12-08T06:00:00Z',
      'media': <dynamic>[],
      'links': <dynamic>[],
      'created_at': '2026-12-08T05:00:00Z',
    });

    final post = await _datasource(adapter).fetchPost(postId: 'p1');

    expect(post.groupName, '');
    expect(post.caption, '');
    expect(post.media, isEmpty);
    expect(post.likeCount, 0);
    expect(post.likedByMe, isFalse);
  });

  test('a deleted post is a NotFoundException', () async {
    final adapter = _Adapter({'detail': 'Post not found'}, status: 404);

    expect(
      () => _datasource(adapter).fetchPost(postId: 'gone'),
      throwsA(isA<NotFoundException>()),
    );
  });

  test('a server error is a ServerException', () async {
    final adapter = _Adapter({'detail': 'boom'}, status: 500);

    expect(
      () => _datasource(adapter).fetchPost(postId: 'p1'),
      throwsA(isA<ServerException>()),
    );
  });

  test(
    'the post is readable by guests and sends the token when there is one',
    () {
      expect(ProtectedRoutes.isOptional('/groups/author/posts/p1'), isTrue);
      expect(ProtectedRoutes.isProtected('/groups/author/posts/p1'), isFalse);
      // The like routes under it stay protected.
      expect(
        ProtectedRoutes.isProtected('/groups/author/posts/p1/likes'),
        isTrue,
      );
    },
  );
}
