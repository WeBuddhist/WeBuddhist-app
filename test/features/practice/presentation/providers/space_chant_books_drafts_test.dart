import 'dart:async';

import 'package:flutter_pecha/core/config/locale/locale_notifier.dart';
import 'package:flutter_pecha/core/error/failures.dart';
import 'package:flutter_pecha/features/auth/presentation/providers/auth_notifier.dart';
import 'package:flutter_pecha/features/auth/presentation/providers/state_providers.dart';
import 'package:flutter_pecha/features/auth/presentation/state/auth_state.dart';
import 'package:flutter_pecha/features/practice/domain/entities/chant_book.dart';
import 'package:flutter_pecha/features/practice/domain/repositories/chants_page_repository.dart';
import 'package:flutter_pecha/features/practice/presentation/providers/chants_page_providers.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';

class _Auth extends StateNotifier<AuthState> implements AuthNotifier {
  _Auth() : super(const AuthState(isLoggedIn: true));

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _Language extends StateNotifier<String>
    implements ContentLanguageNotifier {
  _Language() : super('en');

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

/// Serves one public book and counts the feed reads.
class _Repository implements ChantsPageRepository {
  int feedReads = 0;

  @override
  Future<Either<Failure, SpaceChantBooks>> getSpaceChantBooks({
    required String language,
    String? spaceId,
  }) async {
    feedReads++;
    return const Right(
      SpaceChantBooks(
        yours: [
          ChantBook(id: 'pub', name: 'Public', source: ChantBookSource.space),
        ],
      ),
    );
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

const _draft = ChantBook(
  id: 'draft',
  name: 'Draft',
  source: ChantBookSource.space,
  isDraft: true,
);

(ProviderContainer, _Repository) _container(Future<List<ChantBook>> drafts) {
  final repository = _Repository();
  final container = ProviderContainer(
    overrides: [
      authProvider.overrideWith((ref) => _Auth()),
      contentLanguageProvider.overrideWith((ref) => _Language()),
      chantsPageRepositoryProvider.overrideWithValue(repository),
      spaceDraftChantBooksProvider.overrideWith((ref) => drafts),
    ],
  );
  return (container, repository);
}

List<String> _yours(Either<Failure, SpaceChantBooks> result) =>
    result
        .getOrElse((_) => throw StateError('failed'))
        .yours
        .map((b) => b.id)
        .toList();

void main() {
  test('the public books do not wait for drafts still loading', () async {
    final drafts = Completer<List<ChantBook>>();
    final (container, repository) = _container(drafts.future);
    addTearDown(container.dispose);
    final sub = container.listen(spaceChantBooksProvider, (_, _) {});
    addTearDown(sub.close);

    expect(_yours(await container.read(spaceChantBooksProvider.future)), [
      'pub',
    ]);

    // Drafts that land later read the books again, drafts first.
    drafts.complete([_draft]);
    await pumpEventQueue();
    expect(_yours(await container.read(spaceChantBooksProvider.future)), [
      'draft',
      'pub',
    ]);
    expect(repository.feedReads, 2);
  });

  test('drafts already read come with the books, read once', () async {
    final (container, repository) = _container(Future.value([_draft]));
    addTearDown(container.dispose);
    final sub = container.listen(spaceChantBooksProvider, (_, _) {});
    addTearDown(sub.close);
    await container.read(spaceDraftChantBooksProvider.future);

    expect(_yours(await container.read(spaceChantBooksProvider.future)), [
      'draft',
      'pub',
    ]);
    await pumpEventQueue();
    expect(repository.feedReads, 1);
  });

  test('no drafts never reads the books again', () async {
    final drafts = Completer<List<ChantBook>>();
    final (container, repository) = _container(drafts.future);
    addTearDown(container.dispose);
    final sub = container.listen(spaceChantBooksProvider, (_, _) {});
    addTearDown(sub.close);

    await container.read(spaceChantBooksProvider.future);
    drafts.complete(const []);
    await pumpEventQueue();

    expect(_yours(await container.read(spaceChantBooksProvider.future)), [
      'pub',
    ]);
    expect(repository.feedReads, 1);
  });
}
