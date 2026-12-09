import 'package:flutter/material.dart';
import 'package:flutter_pecha/core/error/failures.dart';
import 'package:flutter_pecha/core/l10n/generated/app_localizations.dart';
import 'package:flutter_pecha/features/practice/data/models/chant_book_owner.dart';
import 'package:flutter_pecha/features/practice/data/models/my_recitation_collection_models.dart';
import 'package:flutter_pecha/features/practice/presentation/providers/space_chant_book_admin_providers.dart';
import 'package:flutter_pecha/features/space_practices/presentation/widgets/space_practices_admin_tab.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';

Future<void> _pump(
  WidgetTester tester, {
  required Either<Failure, List<MyRecitationCollectionModel>> books,
  required bool hasPractices,
  ValueChanged<int>? onRead,
  bool practicesFailed = false,
  VoidCallback? onRetryPractices,
  VoidCallback? onRequestMala,
  Widget? header,
}) async {
  var reads = 0;
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        spaceChantBooksForEditorsProvider.overrideWith((ref, spaceId) async {
          onRead?.call(++reads);
          return books;
        }),
      ],
      child: MaterialApp(
        locale: const Locale('en'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: NestedScrollView(
            headerSliverBuilder:
                (context, _) => [
                  SliverOverlapAbsorber(
                    handle: NestedScrollView.sliverOverlapAbsorberHandleFor(
                      context,
                    ),
                    sliver: const SliverToBoxAdapter(child: SizedBox.shrink()),
                  ),
                ],
            body: SpacePracticesAdminTab(
              spaceId: 's1',
              isDark: false,
              pageStorageKey: 'practices',
              hasPractices: hasPractices,
              practices: const SliverToBoxAdapter(child: Text('published')),
              practicesFailed: practicesFailed,
              onRetryPractices: onRetryPractices,
              onRequestMala: onRequestMala,
              header: header,
            ),
          ),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

const _failed = Left<Failure, List<MyRecitationCollectionModel>>(
  NetworkFailure('offline'),
);

void main() {
  testWidgets('no practices and no drafts: the empty state', (tester) async {
    await _pump(tester, books: const Right([]), hasPractices: false);

    expect(find.text('No practices yet'), findsOneWidget);
    expect(find.text('Add practice'), findsOneWidget);
  });

  testWidgets('drafts show under Drafts, marked Draft', (tester) async {
    await _pump(
      tester,
      books: const Right([
        MyRecitationCollectionModel(
          id: 'c1',
          name: 'Morning chants',
          itemCount: 0,
          status: ChantBookStatus.draft,
        ),
      ]),
      hasPractices: false,
    );

    expect(find.text('DRAFTS'), findsOneWidget);
    expect(find.text('Morning chants'), findsOneWidget);
    expect(find.text('No practices yet'), findsNothing);
  });

  testWidgets('a failed drafts read is an error with Retry, not empty', (
    tester,
  ) async {
    var reads = 0;
    await _pump(
      tester,
      books: _failed,
      hasPractices: false,
      onRead: (count) => reads = count,
    );

    expect(find.text('No practices yet'), findsNothing);
    expect(find.text("Couldn't load draft chant books."), findsOneWidget);

    await tester.tap(find.text('Retry'));
    await tester.pumpAndSettle();
    expect(reads, 2);
  });

  testWidgets('a failed drafts read keeps the header, such as the malas', (
    tester,
  ) async {
    await _pump(
      tester,
      books: _failed,
      hasPractices: false,
      header: const SliverToBoxAdapter(child: Text('malas')),
    );

    expect(find.text('malas'), findsOneWidget);
    expect(find.text("Couldn't load draft chant books."), findsOneWidget);
  });

  testWidgets('no practices and no drafts keeps the header above empty', (
    tester,
  ) async {
    await _pump(
      tester,
      books: const Right([]),
      hasPractices: false,
      header: const SliverToBoxAdapter(child: Text('malas')),
    );

    expect(find.text('malas'), findsOneWidget);
    expect(find.text('No practices yet'), findsOneWidget);
  });

  testWidgets('with published practices the error sits above them', (
    tester,
  ) async {
    await _pump(tester, books: _failed, hasPractices: true);

    expect(find.text("Couldn't load draft chant books."), findsOneWidget);
    expect(find.text('published'), findsOneWidget);
  });

  testWidgets('a failed practices read is an error with Retry, not empty', (
    tester,
  ) async {
    var retried = 0;
    await _pump(
      tester,
      books: const Right([]),
      hasPractices: false,
      practicesFailed: true,
      onRetryPractices: () => retried++,
    );

    expect(find.text('No practices yet'), findsNothing);
    expect(
      find.text('Unable to load practices. Please try again.'),
      findsOneWidget,
    );
    await tester.tap(find.text('Retry'));
    expect(retried, 1);
  });

  group('Request a new mala in the + sheet', () {
    testWidgets('is missing without onRequestMala, as for a Page', (
      tester,
    ) async {
      await _pump(tester, books: const Right([]), hasPractices: false);

      await tester.tap(find.text('Add practice'));
      await tester.pumpAndSettle();

      expect(find.text('Add accumulator'), findsOneWidget);
      expect(find.text('Request a new mala'), findsNothing);
    });

    testWidgets('closes the sheet and runs onRequestMala once', (
      tester,
    ) async {
      var requested = 0;
      await _pump(
        tester,
        books: const Right([]),
        hasPractices: false,
        onRequestMala: () => requested++,
      );

      await tester.tap(find.text('Add practice'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Request a new mala'));
      await tester.pumpAndSettle();

      expect(requested, 1);
      expect(find.text('Add accumulator'), findsNothing);
    });
  });
}
