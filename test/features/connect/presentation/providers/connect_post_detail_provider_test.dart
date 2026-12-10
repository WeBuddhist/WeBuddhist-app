import 'package:flutter_pecha/core/config/locale/locale_notifier.dart';
import 'package:flutter_pecha/core/error/failures.dart';
import 'package:flutter_pecha/features/auth/presentation/providers/auth_notifier.dart';
import 'package:flutter_pecha/features/auth/presentation/providers/state_providers.dart';
import 'package:flutter_pecha/features/auth/presentation/state/auth_state.dart';
import 'package:flutter_pecha/features/connect/domain/entities/connect_post.dart';
import 'package:flutter_pecha/features/connect/domain/repositories/connect_repository.dart';
import 'package:flutter_pecha/features/connect/presentation/providers/connect_post_detail_provider.dart';
import 'package:flutter_pecha/features/connect/presentation/providers/connect_providers.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';

class _Repo extends Fake implements ConnectRepository {
  final languages = <String?>[];
  Failure? failure;

  @override
  Future<Either<Failure, ConnectPost>> getPost({
    required String postId,
    String? translationLanguage,
  }) async {
    languages.add(translationLanguage);
    if (failure != null) return Left(failure!);
    return Right(
      ConnectPost(
        id: postId,
        groupId: 'g1',
        groupName: 'Sera Monastery',
        caption: 'Morning prayers',
        status: 'PUBLISHED',
        creatorName: 'Tenzin',
      ),
    );
  }
}

class _ContentLanguage extends StateNotifier<String>
    implements ContentLanguageNotifier {
  _ContentLanguage(super.code);

  void change(String code) => state = code;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _Auth extends StateNotifier<AuthState> implements AuthNotifier {
  _Auth() : super(const AuthState(isLoggedIn: false));

  void signIn() => state = const AuthState(isLoggedIn: true);

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  late _Repo repo;
  late _ContentLanguage language;
  late _Auth auth;
  late ProviderContainer container;
  final provider = connectPostDetailProvider('p1');

  setUp(() {
    repo = _Repo();
    language = _ContentLanguage('bo');
    auth = _Auth();
    container = ProviderContainer(
      overrides: [
        connectRepositoryProvider.overrideWithValue(repo),
        contentLanguageProvider.overrideWith((ref) => language),
        authProvider.overrideWith((ref) => auth),
      ],
    );
    addTearDown(container.dispose);
  });

  /// Starts the load and keeps the autoDispose provider alive for the test.
  Future<ConnectPost> load() {
    container.listen(provider, (_, _) {});
    return container.read(provider.future);
  }

  test('loads the post in the reader\'s language', () async {
    final post = await load();

    expect(post.id, 'p1');
    expect(post.groupName, 'Sera Monastery');
    expect(repo.languages, ['BO']);
  });

  test(
    'a language the server cannot translate into asks for English',
    () async {
      language.change('hi');

      await container.read(provider.future);

      expect(repo.languages, ['EN']);
    },
  );

  test('a deleted post surfaces the NotFoundFailure', () async {
    repo.failure = const NotFoundFailure('Groups not found');

    await expectLater(load(), throwsA(isA<NotFoundFailure>()));
    expect(container.read(provider).error, isA<NotFoundFailure>());
  });

  test('reloads when the content language changes', () async {
    await load();

    language.change('zh');
    await container.read(provider.future);

    expect(repo.languages, ['BO', 'ZH']);
  });

  test('reloads when the reader signs in', () async {
    await load();

    auth.signIn();
    await container.read(provider.future);

    expect(repo.languages, hasLength(2));
  });
}
