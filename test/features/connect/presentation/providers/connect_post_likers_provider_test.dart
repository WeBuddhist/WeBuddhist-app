import 'package:flutter_pecha/core/error/failures.dart';
import 'package:flutter_pecha/features/connect/domain/entities/connect_post_comment.dart';
import 'package:flutter_pecha/features/connect/domain/entities/connect_post_liker.dart';
import 'package:flutter_pecha/features/connect/domain/repositories/connect_repository.dart';
import 'package:flutter_pecha/features/connect/presentation/providers/connect_post_likers_provider.dart';
import 'package:flutter_pecha/features/connect/presentation/providers/connect_providers.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';

class _Repo extends Fake implements ConnectRepository {
  final skips = <int>[];
  bool fail = false;

  /// u2 slides onto the second page when someone likes in between.
  final pages = {
    0: ['u1', 'u2'],
    2: ['u2', 'u3'],
  };

  @override
  Future<Either<Failure, ConnectPostLikersPage>> getPostLikers({
    required String postId,
    int skip = 0,
    int limit = 20,
  }) async {
    skips.add(skip);
    if (fail) return const Left(ServerFailure('nope'));
    return Right(
      ConnectPostLikersPage(
        likers: [
          for (final id in pages[skip]!)
            ConnectPostLiker(
              userId: id,
              user: const ConnectPostCommentUser(email: ''),
            ),
        ],
        skip: skip,
        limit: limit,
        total: 4,
      ),
    );
  }
}

void main() {
  late _Repo repo;
  late ProviderContainer container;
  final provider = connectPostLikersProvider('p1');

  setUp(() {
    repo = _Repo();
    container = ProviderContainer(
      overrides: [connectRepositoryProvider.overrideWithValue(repo)],
    );
    addTearDown(container.dispose);
  });

  List<String> ids() =>
      container.read(provider).likers.map((l) => l.userId).toList();

  test('pages to the end without repeating anyone', () async {
    container.listen(provider, (_, _) {});
    await pumpEventQueue();
    expect(ids(), ['u1', 'u2']);
    expect(container.read(provider).total, 4);

    await container.read(provider.notifier).loadMore();
    expect(ids(), ['u1', 'u2', 'u3']);
    expect(container.read(provider).hasMore, isFalse);

    await container.read(provider.notifier).loadMore();
    expect(repo.skips, [0, 2]);
  });

  test('a failed page keeps the list and can be retried', () async {
    container.listen(provider, (_, _) {});
    await pumpEventQueue();

    repo.fail = true;
    await container.read(provider.notifier).loadMore();
    expect(container.read(provider).error, 'nope');
    expect(ids(), ['u1', 'u2']);

    repo.fail = false;
    await container.read(provider.notifier).loadMore();
    expect(container.read(provider).error, isNull);
    expect(ids(), ['u1', 'u2', 'u3']);
    expect(repo.skips, [0, 2, 2]);
  });
}
