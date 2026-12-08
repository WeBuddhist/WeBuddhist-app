import 'package:flutter/material.dart';
import 'package:flutter_pecha/core/constants/app_assets.dart';
import 'package:flutter_pecha/core/l10n/generated/app_localizations.dart';
import 'package:flutter_pecha/features/connect/presentation/widgets/connect_practice_card.dart';
import 'package:flutter_pecha/features/group_profile/domain/entities/group_practice.dart';
import 'package:flutter_pecha/features/practice/presentation/widgets/chants/chant_book_card.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

GroupPractice _chantBook({int itemCount = 7, int audioItemCount = 0}) =>
    GroupPractice(
      type: GroupPracticeType.collection,
      groupId: 'space-1',
      groupName: 'International Tipitaka Chanting',
      collection: GroupRecitationCollection(
        id: 'book-1',
        groupId: 'space-1',
        name: 'Abhidhamma || English',
        itemCount: itemCount,
        audioItemCount: audioItemCount,
      ),
    );

/// Pumps the card in a [width]-wide column and returns the paths it opened.
Future<List<String>> _pump(
  WidgetTester tester,
  GroupPractice practice, {
  double width = 390,
}) async {
  final opened = <String>[];
  final router = GoRouter(
    routes: [
      GoRoute(
        path: '/',
        builder:
            (context, _) => Scaffold(
              body: Align(
                alignment: Alignment.topCenter,
                child: SizedBox(
                  width: width,
                  child: ConnectPracticeCard(
                    practice: practice,
                    showGroupLink: false,
                  ),
                ),
              ),
            ),
      ),
      GoRoute(
        path: '/home/group/:groupId/recitation-collections/:collectionId',
        builder: (context, state) {
          opened.add(state.uri.path);
          return const Scaffold();
        },
      ),
    ],
  );
  await tester.pumpWidget(
    ProviderScope(
      child: MaterialApp.router(
        locale: const Locale('en'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        routerConfig: router,
      ),
    ),
  );
  await tester.pump();
  return opened;
}

void main() {
  testWidgets('a chant book uses the Chants card, not a banner', (
    tester,
  ) async {
    await _pump(tester, _chantBook(audioItemCount: 4));

    final card = find.byType(ChantBookCard);
    expect(card, findsOneWidget);
    expect(find.byType(AspectRatio), findsNothing);

    // A square cover at the feed size, with the count and the audio mark.
    final cover = find.descendant(
      of: card,
      matching: find.byWidgetPredicate(
        (w) => w is SizedBox && w.width == w.height && w.width != null,
      ),
    );
    expect(
      tester.getSize(cover.first),
      const Size.square(ConnectPracticeCard.chantBookCoverWidth),
    );
    expect(find.text('7 chants'), findsOneWidget);
    expect(find.byIcon(AppAssets.chantAudio), findsOneWidget);
    expect(find.text('Abhidhamma || English'), findsOneWidget);
  });

  testWidgets('no audio mark when no chant has a recording', (tester) async {
    await _pump(tester, _chantBook());

    expect(find.text('7 chants'), findsOneWidget);
    expect(find.byIcon(AppAssets.chantAudio), findsNothing);
  });

  testWidgets('the cover shrinks to fit a narrow screen', (tester) async {
    await _pump(tester, _chantBook(), width: 180);

    // 180 less the card's 16pt padding on each side.
    expect(tester.getSize(find.byType(ChantBookCard)).width, 148);
    expect(tester.takeException(), isNull);
  });

  testWidgets('tapping the cover opens the chant book', (tester) async {
    final opened = await _pump(tester, _chantBook());

    await tester.tap(find.text('7 chants'));
    await tester.pumpAndSettle();

    expect(opened, ['/home/group/space-1/recitation-collections/book-1']);
  });
}
