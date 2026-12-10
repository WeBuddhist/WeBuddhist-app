import 'package:flutter/material.dart';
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
      final page = ReelModel.listPageFromJson({
        'reels': [
          _json('r1'),
          {'id': 'broken', 'type': 'hologram'},
        ],
        'skip': 20,
        'limit': 2,
        'total': 25,
      });
      expect([for (final r in page.reels) r.id], ['r1']);
      expect(page.nextSkip, 22);
      expect(page.hasMore, isTrue);
      expect(
        ReelModel.listPageFromJson({'reels': [], 'skip': 0, 'total': 0}).hasMore,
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
}
