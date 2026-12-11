import 'package:flutter/material.dart';
import 'package:flutter_pecha/core/config/locale/locale_notifier.dart';
import 'package:flutter_pecha/core/config/router/app_routes.dart';
import 'package:flutter_pecha/core/error/exceptions.dart';
import 'package:flutter_pecha/core/l10n/generated/app_localizations.dart';
import 'package:flutter_pecha/features/learn/data/models/reel_model.dart';
import 'package:flutter_pecha/features/learn/domain/entities/reel.dart';
import 'package:flutter_pecha/features/learn/presentation/providers/reel_actions.dart';
import 'package:flutter_pecha/features/learn/presentation/providers/reels_providers.dart';
import 'package:flutter_pecha/features/learn/presentation/providers/space_reels_providers.dart';
import 'package:flutter_pecha/features/learn/presentation/screens/learn_screen.dart';
import 'package:flutter_pecha/features/learn/presentation/widgets/reel_carousel_page.dart';
import 'package:flutter_pecha/features/learn/presentation/widgets/space_reel_feed.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../helpers/fake_space_reels_datasource.dart';

Reel _reel(String id, {String space = 's1'}) => Reel(
  id: id,
  type: ReelType.carousel,
  space: ReelSpace(id: space, name: 'Space $space'),
  caption: 'Caption $id',
  language: 'EN',
  images: const [ReelImage(url: 'https://x/1.webp')],
  counts: const ReelCounts(likes: 3),
  viewer: const ReelViewer(),
);

Map<String, dynamic> _json(String id, {Map<String, dynamic>? counts}) => {
  'id': id,
  'type': 'carousel',
  'images': [
    {'url': 'https://x/1.webp'},
  ],
  if (counts != null) 'counts': counts,
};

void main() {
  group('parsing', () {
    test('reads counts.views when the server sends it', () {
      final withViews = ReelModel.fromJson(
        _json('r1', counts: {'likes': 2, 'views': 4310}),
      )!;
      final without = ReelModel.fromJson(_json('r2', counts: {'likes': 2}))!;
      expect(withViews.counts.views, 4310);
      expect(without.counts.views, isNull);
      // A like keeps the views it had.
      expect(withViews.counts.copyWith(likes: 3).views, 4310);
    });

    test('a list page counts reels it skipped when paging on', () {
      final page = ReelModel.listPageFromJson(
        {
          'reels': [
            _json('r1'),
            {'id': 'broken', 'type': 'hologram'},
          ],
          'skip': 20,
          'limit': 2,
          'total': 25,
        },
        skip: 20,
        limit: 2,
      );
      expect([for (final r in page.reels) r.id], ['r1']);
      expect(page.nextSkip, 22);
      expect(page.hasMore, isTrue);
      expect(
        ReelModel.listPageFromJson(
          {'reels': [], 'skip': 0, 'total': 0},
          skip: 0,
          limit: 21,
        ).hasMore,
        isFalse,
      );
    });

    test('pages on from the skip asked for, not the echo', () {
      // No echo at all, and a wrong one: both page on from 21.
      for (final echo in [null, 0]) {
        final page = ReelModel.listPageFromJson(
          {
            'reels': [_json('r22'), _json('r23')],
            if (echo != null) 'skip': echo,
            'total': 30,
          },
          skip: 21,
          limit: 2,
        );
        expect(page.nextSkip, 23);
        expect(page.hasMore, isTrue);
      }
    });

    test('without a total, a full page means there may be more', () {
      Map<String, dynamic> reels(int n) => {
        'reels': [for (var i = 0; i < n; i++) _json('r$i')],
      };
      expect(
        ReelModel.listPageFromJson(reels(2), skip: 0, limit: 2).hasMore,
        isTrue,
      );
      expect(
        ReelModel.listPageFromJson(reels(1), skip: 2, limit: 2).hasMore,
        isFalse,
      );
    });
  });

  test('the profile link from a reel carries the reel', () {
    expect(
      AppRoutes.groupProfilePath('g1', source: 'learn', justWatchedReelId: 'r9'),
      '/home/group/g1?from=learn&just_watched=r9',
    );
  });

  group('SpaceReelsNotifier', () {
    test('pages with skip until the total is reached', () async {
      final ds = FakeSpaceReelsDatasource(
        reels: [for (var i = 0; i < 25; i++) _reel('r$i')],
      );
      final notifier = SpaceReelsNotifier(spaceId: 's1', datasource: ds);
      await notifier.ensureLoaded();
      expect(notifier.state.reels, hasLength(21));
      expect(notifier.state.hasMore, isTrue);

      await notifier.loadMore();
      expect(notifier.state.reels, hasLength(25));
      expect(notifier.state.hasMore, isFalse);
      await notifier.loadMore();
      expect(ds.requests, [0, 21]);
    });

    test('a server that echoes no skip still reaches the end', () async {
      final ds = _NoEchoDatasource(25);
      final notifier = SpaceReelsNotifier(spaceId: 's1', datasource: ds);
      await notifier.ensureLoaded();
      await notifier.loadMore();
      await notifier.loadMore();
      expect(notifier.state.reels, hasLength(25));
      expect(notifier.state.hasMore, isFalse);
      expect(ds.requests, [0, 21]);
    });

    test("asks for captions in the reader's language", () async {
      final ds = FakeSpaceReelsDatasource(
        reels: [for (var i = 0; i < 25; i++) _reel('r$i')],
      );
      final notifier = SpaceReelsNotifier(
        spaceId: 's1',
        datasource: ds,
        translationLanguage: () => 'bo',
      );
      await notifier.ensureLoaded();
      await notifier.loadMore();
      expect(ds.translationLanguages, ['bo', 'bo']);
    });

    test('a first page with nothing usable looks further before calling '
        'the space empty', () async {
      // Pages at skip 0 and 21 parse to nothing; the third has reels.
      final ds = _SparseDatasource(emptyUpTo: 42, count: 50);
      final notifier = SpaceReelsNotifier(spaceId: 's1', datasource: ds);
      await notifier.ensureLoaded();
      expect(ds.requests, [0, 21, 42]);
      expect(notifier.state.reels, isNotEmpty);
      expect(notifier.state.hasLoaded, isTrue);
    });

    test('more pages that add nothing are skipped, then left to a retry', () async {
      // The first page has reels, then five pages with nothing usable.
      final ds = _SparseDatasource(emptyFrom: 21, emptyUpTo: 126, count: 200);
      final notifier = SpaceReelsNotifier(spaceId: 's1', datasource: ds);
      await notifier.ensureLoaded();
      final first = notifier.state.reels.length;

      await notifier.loadMore();
      // Five pages in a row added nothing: stop, keep the skip, offer a retry.
      expect(ds.requests, [0, 21, 42, 63, 84, 105]);
      expect(notifier.state.reels, hasLength(first));
      expect(notifier.state.loadMoreFailed, isTrue);
      expect(notifier.state.isLoadingMore, isFalse);
      expect(notifier.state.nextSkip, 126);

      await notifier.loadMore();
      expect(ds.requests.last, 126);
      expect(notifier.state.reels.length, greaterThan(first));
      expect(notifier.state.loadMoreFailed, isFalse);
    });

    test('a failed first page is kept as the error', () async {
      final ds = FakeSpaceReelsDatasource()
        ..failWith = const NetworkException('offline');
      final notifier = SpaceReelsNotifier(spaceId: 's1', datasource: ds);
      await notifier.ensureLoaded();
      expect(notifier.state.hasLoaded, isTrue);
      expect(notifier.state.error, isNotNull);
      expect(notifier.state.reels, isEmpty);
    });
  });

  test('a like from the viewer shows on the space list too', () async {
    SharedPreferences.setMockInitialValues({});
    final ds = _LikingDatasource(reels: [_reel('r1'), _reel('r2')]);
    final container = ProviderContainer(
      overrides: [reelsRemoteDatasourceProvider.overrideWithValue(ds)],
    );
    addTearDown(container.dispose);
    final sub = container.listen(spaceReelsProvider('s1'), (_, _) {});
    addTearDown(sub.close);
    await container.read(spaceReelsProvider('s1').notifier).ensureLoaded();

    final reel = container.read(spaceReelsProvider('s1')).reels.first;
    expect(await container.read(reelActionsProvider).toggleLike(reel), isTrue);

    final liked = container.read(spaceReelsProvider('s1')).reels.first;
    expect(liked.viewer.liked, isTrue);
    expect(liked.counts.likes, 4);
    expect(ds.liked, ['r1']);
  });

  test('not interested takes the reel out of the space list too', () async {
    SharedPreferences.setMockInitialValues({});
    final ds = _LikingDatasource(reels: [_reel('r1'), _reel('r2')]);
    final container = ProviderContainer(
      overrides: [reelsRemoteDatasourceProvider.overrideWithValue(ds)],
    );
    addTearDown(container.dispose);
    final sub = container.listen(spaceReelsProvider('s1'), (_, _) {});
    addTearDown(sub.close);
    await container.read(spaceReelsProvider('s1').notifier).ensureLoaded();
    List<String> ids() => [
      for (final r in container.read(spaceReelsProvider('s1')).reels) r.id,
    ];

    final reel = container.read(spaceReelsProvider('s1')).reels.first;
    final undo = await container
        .read(reelActionsProvider)
        .markNotInterested(reel);
    expect(ids(), ['r2']);

    await undo!();
    expect(ids(), ['r1', 'r2']);
  });

  test('a new content language starts the space list over', () async {
    SharedPreferences.setMockInitialValues({});
    final ds = FakeSpaceReelsDatasource(reels: [_reel('r1'), _reel('r2')]);
    final language = _ContentLanguage();
    final container = ProviderContainer(
      overrides: [
        reelsRemoteDatasourceProvider.overrideWithValue(ds),
        contentLanguageProvider.overrideWith((ref) => language),
      ],
    );
    addTearDown(container.dispose);
    final sub = container.listen(spaceReelsProvider('s1'), (_, _) {});
    addTearDown(sub.close);
    await container.read(spaceReelsProvider('s1').notifier).ensureLoaded();
    expect(ds.translationLanguages, ['en']);

    language.state = 'bo';
    await pumpEventQueue();
    expect(ds.translationLanguages, ['en', 'bo']);
    expect(ds.requests, [0, 0]);
  });

  group('the space viewer', () {
    Future<void> pumpViewer(
      WidgetTester tester,
      FakeSpaceReelsDatasource ds, {
      required int initialIndex,
    }) async {
      SharedPreferences.setMockInitialValues({});
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            reelViewerSignedInProvider.overrideWithValue(true),
            reelsRemoteDatasourceProvider.overrideWithValue(ds),
          ],
          child: MaterialApp(
            locale: const Locale('en'),
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: Builder(
              builder: (context) => Scaffold(
                body: TextButton(
                  onPressed: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => LearnScreen(
                        space: SpaceReelsArgs(
                          spaceId: 's1',
                          initialIndex: initialIndex,
                        ),
                      ),
                    ),
                  ),
                  child: const Text('profile'),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('profile'));
      await tester.pumpAndSettle();
    }

    testWidgets('opens on the tapped reel, with a back button, not the tabs', (
      tester,
    ) async {
      final ds = FakeSpaceReelsDatasource(
        reels: [_reel('r0'), _reel('r1'), _reel('r2')],
      );
      await pumpViewer(tester, ds, initialIndex: 1);

      final page = tester.widget<ReelCarouselPage>(
        find.byType(ReelCarouselPage).hitTestable(),
      );
      expect(page.reel.id, 'r1');
      expect(page.active, isTrue);
      expect(find.byType(SpaceReelsBackBar), findsOneWidget);
      expect(find.text('For you'), findsNothing);

      await tester.pumpWidget(const SizedBox());
    });

    testWidgets('clean view gives the back button back on the Retry page', (
      tester,
    ) async {
      // One page of reels, and a next page that fails: the pager ends on
      // Retry, which has no button that leaves clean view.
      final ds =
          FakeSpaceReelsDatasource(
              reels: [for (var i = 0; i < 30; i++) _reel('r$i')],
            )
            ..failWith = const ServerException('down')
            ..failFromSkip = 21;
      await pumpViewer(tester, ds, initialIndex: 20);

      double backBarOpacity() =>
          tester
              .widget<AnimatedOpacity>(
                find.ancestor(
                  of: find.byType(SpaceReelsBackBar),
                  matching: find.byType(AnimatedOpacity),
                ),
              )
              .opacity;

      tester
          .widget<ReelCarouselPage>(find.byType(ReelCarouselPage).hitTestable())
          .onCleanViewChanged!(true);
      await tester.pumpAndSettle();
      expect(backBarOpacity(), 0, reason: 'clean view hides it over a reel');

      await tester.drag(find.byType(PageView).first, const Offset(0, -600));
      await tester.pumpAndSettle();
      expect(find.text('Try again'), findsOneWidget);
      expect(backBarOpacity(), 1);

      // Back on a reel, clean view is still on.
      await tester.drag(find.byType(PageView).first, const Offset(0, 600));
      await tester.pumpAndSettle();
      expect(backBarOpacity(), 0);

      await tester.pumpWidget(const SizedBox());
    });

    testWidgets("tapping the reel's space goes back to its profile", (
      tester,
    ) async {
      final ds = FakeSpaceReelsDatasource(reels: [_reel('r0')]);
      await pumpViewer(tester, ds, initialIndex: 0);

      await tester.tap(find.text('Space s1').hitTestable());
      await tester.pumpAndSettle();
      expect(find.byType(LearnScreen), findsNothing);
      expect(find.text('profile'), findsOneWidget);

      await tester.pumpWidget(const SizedBox());
    });
  });
}

class _LikingDatasource extends FakeSpaceReelsDatasource {
  _LikingDatasource({super.reels});

  final liked = <String>[];

  @override
  Future<void> like(String reelId) async => liked.add(reelId);

  @override
  Future<void> markNotInterested(String reelId) async {}

  @override
  Future<void> undoNotInterested(String reelId) async {}
}

/// Parses real replies that carry no `skip`, as the backend may send.
class _NoEchoDatasource extends FakeSpaceReelsDatasource {
  _NoEchoDatasource(this.count);

  final int count;

  @override
  Future<ReelListPage> fetchSpaceReels(
    String spaceId, {
    int skip = 0,
    int limit = 21,
    String? translationLanguage,
  }) async {
    requests.add(skip);
    final end = (skip + limit).clamp(0, count);
    return ReelModel.listPageFromJson(
      {
        'reels': [for (var i = skip; i < end; i++) _json('r$i')],
        'total': count,
      },
      skip: skip,
      limit: limit,
    );
  }
}

/// Pages whose skip is in [emptyFrom, emptyUpTo) come back with reels the
/// parser skips: counted as received, but none usable.
class _SparseDatasource extends FakeSpaceReelsDatasource {
  _SparseDatasource({
    this.emptyFrom = 0,
    required this.emptyUpTo,
    required this.count,
  });

  final int emptyFrom;
  final int emptyUpTo;
  final int count;

  @override
  Future<ReelListPage> fetchSpaceReels(
    String spaceId, {
    int skip = 0,
    int limit = 21,
    String? translationLanguage,
  }) async {
    requests.add(skip);
    final end = (skip + limit).clamp(0, count);
    final empty = skip >= emptyFrom && skip < emptyUpTo;
    return ReelListPage(
      reels: empty ? const [] : [for (var i = skip; i < end; i++) _reel('r$i')],
      skip: skip,
      limit: limit,
      received: end - skip,
      total: count,
    );
  }
}

class _ContentLanguage extends StateNotifier<String>
    implements ContentLanguageNotifier {
  _ContentLanguage() : super('en');

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
