import 'package:dio/dio.dart';
import 'package:flutter_pecha/core/error/exceptions.dart';
import 'package:flutter_pecha/core/error/failures.dart';
import 'package:flutter_pecha/features/connect/data/datasource/connect_remote_datasource.dart';
import 'package:flutter_pecha/features/connect/data/repositories/connect_repository_impl.dart';
import 'package:flutter_pecha/features/connect/domain/entities/connect_post.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../helpers/fake_screen_cache_store.dart';

class _FakeRemote extends ConnectRemoteDatasource {
  _FakeRemote() : super(dio: Dio());

  Object? error;
  String? askedPostId;
  String? askedLanguage;

  @override
  Future<ConnectPost> fetchPost({
    required String postId,
    String? translationLanguage,
  }) async {
    askedPostId = postId;
    askedLanguage = translationLanguage;
    if (error != null) throw error!;
    return ConnectPost(
      id: postId,
      groupId: 'g1',
      groupName: 'Sera Monastery',
      caption: 'Morning prayers',
      status: 'PUBLISHED',
      creatorName: 'Tenzin',
    );
  }
}

void main() {
  late _FakeRemote remote;
  late ConnectRepositoryImpl repository;

  setUp(() {
    remote = _FakeRemote();
    repository = ConnectRepositoryImpl(
      remote: remote,
      store: FakeScreenCacheStore(),
    );
  });

  test('getPost returns the post and passes the id and language on', () async {
    final result = await repository.getPost(
      postId: 'p1',
      translationLanguage: 'BO',
    );

    expect(remote.askedPostId, 'p1');
    expect(remote.askedLanguage, 'BO');
    expect(result.getRight().toNullable()?.groupName, 'Sera Monastery');
  });

  test('a deleted post is a NotFoundFailure', () async {
    remote.error = const NotFoundException('Groups not found');

    final result = await repository.getPost(postId: 'gone');

    expect(result.getLeft().toNullable(), isA<NotFoundFailure>());
  });

  test('no connection is a NetworkFailure', () async {
    remote.error = const NetworkException('No internet connection');

    final result = await repository.getPost(postId: 'p1');

    expect(result.getLeft().toNullable(), isA<NetworkFailure>());
  });

  test('a server error is a ServerFailure', () async {
    remote.error = const ServerException('Failed to load post: 500');

    final result = await repository.getPost(postId: 'p1');

    expect(result.getLeft().toNullable(), isA<ServerFailure>());
  });

  test('anything else is an UnknownFailure, not a crash', () async {
    remote.error = StateError('bad json');

    final result = await repository.getPost(postId: 'p1');

    expect(result.getLeft().toNullable(), isA<UnknownFailure>());
  });
}
