import 'package:flutter/material.dart';
import 'package:flutter_pecha/core/constants/app_assets.dart';
import 'package:flutter_pecha/core/error/failures.dart';
import 'package:flutter_pecha/core/l10n/generated/app_localizations.dart';
import 'package:flutter_pecha/features/practice/domain/entities/chant_book.dart';
import 'package:flutter_pecha/features/practice/presentation/providers/chants_page_providers.dart';
import 'package:flutter_pecha/features/practice/presentation/widgets/chants/chant_book_card.dart';
import 'package:flutter_pecha/features/practice/presentation/widgets/chants/chant_filter_pills.dart';
import 'package:flutter_pecha/features/practice/presentation/widgets/chants/chant_section_header.dart';
import 'package:flutter_pecha/features/space_practices/presentation/widgets/space_chant_books_section.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:go_router/go_router.dart';

const _spaceId = 'space-1';
const _unableToLoad = 'Unable to load. Check your connection and try again';

ChantBook _book(int i, {int audio = 0}) => ChantBook(
  id: 'book-$i',
  name: 'Book $i',
  source: ChantBookSource.space,
  chantCount: i,
  audioItemCount: audio,
  subtitle: 'Tipitaka Chanting',
  groupId: _spaceId,
  isJoinedSpace: true,
);

/// The section as the Practices tab draws it: from the space's books.
class _Tab extends ConsumerWidget {
  const _Tab({this.onRetry});

  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final books =
        ref
            .watch(chantBooksOfSpaceProvider(_spaceId))
            .valueOrNull
            ?.fold((_) => const <ChantBook>[], (books) => books.all) ??
        const <ChantBook>[];
    return SingleChildScrollView(
      child: SpaceChantBooksSection(
        spaceId: _spaceId,
        books: books,
        onRetry: onRetry,
      ),
    );
  }
}

/// Pumps the tab and returns how many times the space's books were read.
Future<ValueGetter<int>> _pump(
  WidgetTester tester, {
  required List<ChantBook> books,
  bool isPartial = false,
  VoidCallback? onRetry,
}) async {
  var reads = 0;
  final router = GoRouter(
    routes: [
      GoRoute(
        path: '/',
        builder: (context, _) => Scaffold(body: _Tab(onRetry: onRetry)),
      ),
      GoRoute(
        name: 'home-group-recitation-collection',
        path: '/home/group/:groupId/recitation-collections/:collectionId',
        builder:
            (context, _) => Scaffold(
              body: TextButton(
                onPressed: () => context.pop(),
                child: const Text('Close book'),
              ),
            ),
      ),
    ],
  );
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        chantBooksOfSpaceProvider(_spaceId).overrideWith((ref) async {
          reads++;
          return Right<Failure, SpaceChantBooks>(
            SpaceChantBooks(yours: books, isPartial: isPartial),
          );
        }),
      ],
      child: MaterialApp.router(
        locale: const Locale('en'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        routerConfig: router,
      ),
    ),
  );
  await tester.pumpAndSettle();
  return () => reads;
}

Future<void> _openAndCloseBook(WidgetTester tester, String name) async {
  await tester.tap(find.text(name));
  await tester.pumpAndSettle();
  await tester.tap(find.text('Close book'));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('a rail of Chants cards under "Chant books" with See all', (
    tester,
  ) async {
    await _pump(tester, books: [_book(7, audio: 2), _book(4)]);

    expect(find.text('Chant books'), findsOneWidget);
    expect(find.text('See all'), findsOneWidget);
    expect(find.byType(ChantBookCard), findsNWidgets(2));
    expect(find.text('7 chants'), findsOneWidget);
    expect(find.text('Tipitaka Chanting'), findsNWidgets(2));
    // Only the book with recordings has the audio mark.
    expect(find.byIcon(AppAssets.chantAudio), findsOneWidget);
  });

  testWidgets('a failed read offers Retry and no See all', (tester) async {
    var retried = 0;
    await _pump(tester, books: const [], onRetry: () => retried++);

    expect(find.byType(ChantBookCard), findsNothing);
    expect(find.text('See all'), findsNothing);
    await tester.tap(find.text('Retry'));
    expect(retried, 1);
  });

  testWidgets('See all lists the space\'s books with no tabs or create', (
    tester,
  ) async {
    await _pump(tester, books: [for (var i = 1; i <= 3; i++) _book(i)]);

    await tester.tap(find.text('See all'));
    await tester.pumpAndSettle();

    expect(find.byType(ChantFilterPills), findsNothing);
    expect(find.byType(ChantBookCreateButton), findsNothing);
    expect(find.byIcon(AppAssets.language), findsNothing);
    expect(find.byType(ChantBookCard), findsNWidgets(3));
    expect(find.text('Chant books'), findsOneWidget);
    expect(find.text(_unableToLoad), findsNothing);
  });

  testWidgets('coming back from a book in the rail reads the books again', (
    tester,
  ) async {
    // An editor may have renamed or deleted the book there.
    final reads = await _pump(tester, books: [_book(1)]);
    expect(reads(), 1);

    await _openAndCloseBook(tester, 'Book 1');

    expect(reads(), 2);
  });

  testWidgets('coming back from a book in See all reads the books again', (
    tester,
  ) async {
    final reads = await _pump(tester, books: [_book(1), _book(2)]);
    await tester.tap(find.text('See all'));
    await tester.pumpAndSettle();
    final before = reads();

    await _openAndCloseBook(tester, 'Book 2');

    expect(reads(), before + 1);
    // Still on See all, with the books read again.
    expect(find.byType(ChantFilterPills), findsNothing);
    expect(find.byType(ChantBookCard), findsNWidgets(2));
  });

  testWidgets('See all says when books are missing and retries', (
    tester,
  ) async {
    // A later page failed: the books read so far, marked partial.
    final reads = await _pump(tester, books: [_book(1)], isPartial: true);
    await tester.tap(find.text('See all'));
    await tester.pumpAndSettle();

    expect(find.text(_unableToLoad), findsOneWidget);
    expect(find.byType(ChantBookCard), findsOneWidget);

    final before = reads();
    await tester.tap(find.text('Retry'));
    await tester.pumpAndSettle();
    expect(reads(), before + 1);
  });
}
