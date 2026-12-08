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

const _spaceId = 'space-1';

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

Future<void> _pump(
  WidgetTester tester, {
  required List<ChantBook> books,
  VoidCallback? onRetry,
}) async {
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        chantBooksOfSpaceProvider(
          _spaceId,
        ).overrideWith((ref) async => Right<Failure, List<ChantBook>>(books)),
      ],
      child: MaterialApp(
        locale: const Locale('en'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: SingleChildScrollView(
            child: SpaceChantBooksSection(
              spaceId: _spaceId,
              books: books,
              onRetry: onRetry,
            ),
          ),
        ),
      ),
    ),
  );
  await tester.pump();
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
  });
}
