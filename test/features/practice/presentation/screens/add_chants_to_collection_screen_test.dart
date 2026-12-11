import 'package:flutter/material.dart';
import 'package:flutter_pecha/core/config/locale/locale_notifier.dart';
import 'package:flutter_pecha/core/error/load_error_kind.dart';
import 'package:flutter_pecha/core/l10n/generated/app_localizations.dart';
import 'package:flutter_pecha/features/practice/presentation/providers/practice_recitations_paginated_provider.dart';
import 'package:flutter_pecha/features/practice/presentation/screens/add_chants_to_collection_screen.dart';
import 'package:flutter_pecha/features/recitation/data/models/recitation_model.dart';
import 'package:flutter_pecha/features/recitation/presentation/providers/recitation_search_provider.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

class _FixedContentLanguage extends StateNotifier<String>
    implements ContentLanguageNotifier {
  _FixedContentLanguage() : super('en');

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FixedRecitations extends StateNotifier<PracticeRecitationsState>
    implements PracticeRecitationsNotifier {
  _FixedRecitations(super.state);

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _IdleRecitationSearch extends StateNotifier<RecitationSearchState>
    implements RecitationSearchNotifier {
  _IdleRecitationSearch() : super(const RecitationSearchState());

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

final _chants = [
  RecitationModel(textId: 'refuge', title: 'Refuge'),
  RecitationModel(textId: 'bodhicitta', title: 'Bodhicitta'),
  RecitationModel(textId: 'heart', title: 'Heart Sutra'),
];

/// Opens the picker over a fixed chant list and returns what it pops with.
Future<Future<List<RecitationModel>?>> _open(
  WidgetTester tester, {
  Set<String>? alreadyAdded,
  PracticeRecitationsState? state,
}) async {
  final navigatorKey = GlobalKey<NavigatorState>();
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        contentLanguageProvider.overrideWith((ref) => _FixedContentLanguage()),
        practiceRecitationsPaginatedProvider('en').overrideWith(
          (ref) => _FixedRecitations(
            state ??
                PracticeRecitationsState(recitations: _chants, hasMore: false),
          ),
        ),
        practiceRecitationSearchProvider(
          'en',
        ).overrideWith((ref) => _IdleRecitationSearch()),
      ],
      child: MaterialApp(
        navigatorKey: navigatorKey,
        locale: const Locale('en'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: const Scaffold(),
      ),
    ),
  );
  final result = openAddChantsToCollectionScreen(
    navigatorKey.currentContext!,
    alreadyAdded: alreadyAdded,
  );
  await tester.pumpAndSettle();
  return result;
}

void main() {
  group('the chants could not be loaded', () {
    final l10n = lookupAppLocalizations(const Locale('en'));

    testWidgets('a server error says so, without the technical text', (
      tester,
    ) async {
      await _open(
        tester,
        state: const PracticeRecitationsState(
          error:
              'DioException [bad response]: HTTP 422: Server error\n'
              'Error: HTTP 422: Server error',
          errorKind: LoadErrorKind.server,
        ),
      );

      expect(find.text(l10n.error_server_title), findsOneWidget);
      expect(find.text(l10n.chants_error_server_message), findsOneWidget);
      expect(find.text(l10n.tryAgain), findsOneWidget);
      expect(find.textContaining('HTTP'), findsNothing);
      expect(find.textContaining('DioException'), findsNothing);
      expect(find.textContaining('connection'), findsNothing);
    });

    testWidgets('no connection says to check the connection', (tester) async {
      await _open(
        tester,
        state: const PracticeRecitationsState(
          error: 'No internet connection',
          errorKind: LoadErrorKind.connection,
        ),
      );

      expect(find.text(l10n.error_offline_title), findsOneWidget);
      expect(find.text(l10n.unableToLoad), findsOneWidget);
    });
  });

  testWidgets('a chant already in the book is locked and not returned', (
    tester,
  ) async {
    final result = await _open(tester, alreadyAdded: {'refuge'});

    expect(find.text('Add chants'), findsWidgets);
    await tester.tap(find.text('Refuge'));
    await tester.pump();
    // Nothing new picked: the button still says Add chants.
    expect(find.text('Add 1 chant'), findsNothing);

    await tester.tap(find.text('Bodhicitta'));
    await tester.tap(find.text('Heart Sutra'));
    await tester.pump();
    expect(find.text('Add 2 chants'), findsOneWidget);

    await tester.tap(find.text('Add 2 chants'));
    await tester.pumpAndSettle();
    expect((await result)!.map((c) => c.textId), ['bodhicitta', 'heart']);
  });

  testWidgets('with nothing new picked the button does nothing', (
    tester,
  ) async {
    var popped = false;
    final result = await _open(tester, alreadyAdded: {'refuge'});
    result.then((_) => popped = true);

    await tester.tap(find.text('Add chants').last);
    await tester.pumpAndSettle();

    expect(popped, isFalse);
  });

  testWidgets('the button is solid over the list, picked or not', (
    tester,
  ) async {
    await _open(tester, alreadyAdded: {'refuge'});

    Color buttonColor(String label) =>
        tester
            .widget<Material>(
              find
                  .ancestor(
                    of: find.text(label).last,
                    matching: find.byType(Material),
                  )
                  .first,
            )
            .color!;

    // Nothing picked: greyed out, but the chants behind don't show through.
    final idle = buttonColor('Add chants');
    expect(idle.a, 1.0);

    await tester.tap(find.text('Bodhicitta'));
    await tester.pump();
    final ready = buttonColor('Add 1 chant');
    expect(ready.a, 1.0);
    expect(ready, isNot(idle));
  });
}
