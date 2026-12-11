import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_pecha/core/analytics/analytics_providers.dart';
import 'package:flutter_pecha/core/analytics/analytics_service.dart';
import 'package:flutter_pecha/core/config/locale/locale_notifier.dart';
import 'package:flutter_pecha/core/error/exceptions.dart';
import 'package:flutter_pecha/core/l10n/generated/app_localizations.dart';
import 'package:flutter_pecha/features/auth/presentation/providers/auth_notifier.dart';
import 'package:flutter_pecha/features/auth/presentation/providers/state_providers.dart';
import 'package:flutter_pecha/features/auth/presentation/providers/user_notifier.dart';
import 'package:flutter_pecha/features/auth/presentation/state/auth_state.dart';
import 'package:flutter_pecha/features/auth/presentation/state/user_state.dart';
import 'package:flutter_pecha/features/connect/domain/entities/connect_post.dart';
import 'package:flutter_pecha/features/group_profile/data/datasource/group_profile_remote_datasource.dart';
import 'package:flutter_pecha/features/group_profile/data/repositories/group_profile_repository_impl.dart';
import 'package:flutter_pecha/features/group_profile/domain/entities/group_post_permission.dart';
import 'package:flutter_pecha/features/group_profile/domain/entities/group_practice.dart';
import 'package:flutter_pecha/features/group_profile/domain/entities/group_profile.dart';
import 'package:flutter_pecha/features/group_profile/domain/repositories/group_post_repository.dart';
import 'package:flutter_pecha/features/group_profile/presentation/providers/group_post_providers.dart';
import 'package:flutter_pecha/features/group_profile/presentation/providers/group_profile_providers.dart';
import 'package:flutter_pecha/features/group_profile/presentation/widgets/group_profile_body.dart';
import 'package:flutter_pecha/features/group_profile/presentation/widgets/group_profile_learn_tab.dart';
import 'package:flutter_pecha/features/learn/domain/entities/reel.dart';
import 'package:flutter_pecha/features/learn/presentation/providers/reels_providers.dart';
import 'package:flutter_pecha/features/mala/domain/entities/space_mala.dart';
import 'package:flutter_pecha/features/mala/presentation/providers/space_malas_providers.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';

import '../../../../helpers/fake_screen_cache_store.dart';
import '../../../../helpers/fake_space_reels_datasource.dart';

class _SignedInAuth extends StateNotifier<AuthState> implements AuthNotifier {
  _SignedInAuth() : super(const AuthState(isLoggedIn: true));

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _NoUser extends StateNotifier<UserState> implements UserNotifier {
  _NoUser() : super(const UserState.initial());

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FixedContentLanguage extends StateNotifier<String>
    implements ContentLanguageNotifier {
  _FixedContentLanguage() : super('en');

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _NoopAnalytics implements AnalyticsService {
  @override
  dynamic noSuchMethod(Invocation invocation) => Future<void>.value();
}

class _FakePostRepository extends Fake
    implements GroupPostRepositoryInterface {}

class _FakeRemote extends GroupProfileRemoteDatasource {
  _FakeRemote() : super(dio: Dio());

  List<String> members = const [];
  int memberCalls = 0;
  bool isMember = true;

  @override
  Future<Map<String, dynamic>> fetchGroupProfileJson(
    String groupId, {
    required String language,
  }) async => throw const NetworkException('offline');

  @override
  Future<Map<String, dynamic>> fetchGroupEventsJson(
    String groupId, {
    required String language,
  }) async => {'events': [], 'total': 0, 'skip': 0, 'limit': 20};

  @override
  Future<Map<String, dynamic>> fetchPracticesJson({
    String? groupId,
    required bool includeUnfollowed,
    required String language,
    required int skip,
    required int limit,
    List<GroupPracticeType>? types,
  }) async => {'practices': [], 'total': 0, 'skip': 0, 'limit': 20};

  @override
  Future<Map<String, dynamic>> fetchGroupMembersJson(
    String groupId, {
    required int skip,
    required int limit,
  }) async {
    memberCalls++;
    return {
      'list': [
        for (final name in members)
          {'user_id': name, 'username': name, 'fullname': name},
      ],
      'skip': skip,
      'limit': limit,
      'total_members': members.length,
    };
  }

  @override
  Future<bool> checkFollowStatus(String groupId, GroupType groupType) async =>
      isMember;

  @override
  Future<void> unfollowGroup(String groupId, GroupType groupType) async {
    isMember = false;
  }

  @override
  Future<void> followGroup(String groupId, GroupType groupType) async {
    isMember = true;
  }
}

const _profile = GroupProfile(
  id: 'g1',
  title: 'Semkyed',
  groupType: GroupType.community,
  isPublic: true,
  isFollowing: true,
  joinerCount: 2,
);

/// A video with no cover, so tiles need no network image.
Reel _video(String id, {int? views}) => Reel(
  id: id,
  type: ReelType.video,
  space: const ReelSpace(id: 'g1', name: 'Semkyed'),
  caption: 'Reel $id',
  language: 'EN',
  video: const ReelVideo(mp4Url: 'https://x/v.mp4', duration: Duration.zero),
  counts: ReelCounts(views: views),
  viewer: const ReelViewer(),
);

void main() {
  late FakeSpaceReelsDatasource reels;
  late bool canCreate;

  ProviderContainer makeContainer() {
    final container = ProviderContainer(
      overrides: [
        spaceMalasProvider.overrideWith(
          (ref, groupId) async => const Right(<SpaceMala>[]),
        ),
        authProvider.overrideWith((ref) => _SignedInAuth()),
        userProvider.overrideWith((ref) => _NoUser()),
        contentLanguageProvider.overrideWith((ref) => _FixedContentLanguage()),
        analyticsServiceProvider.overrideWithValue(_NoopAnalytics()),
        reelsRemoteDatasourceProvider.overrideWithValue(reels),
        groupProfileRepositoryProvider.overrideWithValue(
          GroupProfileRepositoryImpl(
            remote: _FakeRemote(),
            store: FakeScreenCacheStore(),
          ),
        ),
        groupMyPermissionProvider.overrideWith(
          () => GroupMyPermissionNotifier(
            (ref, groupId, bind) => GroupPostPermission(
              groupId: groupId,
              canCreateContent: canCreate,
            ),
          ),
        ),
        groupPostsProvider.overrideWith(
          (ref, groupId) => GroupPostsNotifier(
            repository: _FakePostRepository(),
            groupId: groupId,
            stored: ConnectPostsPage(
              posts: const [],
              skip: 0,
              limit: 20,
              total: 0,
            ),
          ),
        ),
      ],
    );
    addTearDown(container.dispose);
    return container;
  }

  setUp(() {
    // The space's Learn tab follows the app's Learn tab.
    dotenv.testLoad(fileInput: 'LEARN_TAB_ENABLED=true\n');
    reels = FakeSpaceReelsDatasource();
    canCreate = false;
  });

  final l10n = lookupAppLocalizations(const Locale('en'));

  Future<void> pump(WidgetTester tester, {String? justWatched}) async {
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: makeContainer(),
        child: MaterialApp(
          locale: const Locale('en'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(
            body: GroupProfileBody(
              profile: _profile,
              isDark: false,
              justWatchedReelId: justWatched,
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  Future<void> unmount(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(milliseconds: 1));
  }

  List<String> tabLabels(WidgetTester tester) => [
    for (final tab in tester.widgetList<Tab>(find.byType(Tab))) tab.text!,
  ];

  TabController tabController(WidgetTester tester) =>
      tester.widget<TabBar>(find.byType(TabBar)).controller!;

  testWidgets('Learn comes second, right after Posts', (tester) async {
    canCreate = true;
    reels.reels = [_video('r1')];
    await pump(tester);

    expect(tabLabels(tester).take(3), [
      l10n.group_tab_posts,
      l10n.group_tab_learn,
      l10n.group_tab_events,
    ]);
    expect(tabController(tester).index, 0);
    await unmount(tester);
  });

  testWidgets('a reader gets Learn only when the space has reels', (
    tester,
  ) async {
    await pump(tester);
    expect(tabLabels(tester), isNot(contains(l10n.group_tab_learn)));
    await unmount(tester);

    reels.reels = [_video('r1')];
    await pump(tester);
    expect(tabLabels(tester), contains(l10n.group_tab_learn));
    await unmount(tester);
  });

  testWidgets('with Learn switched off there is no tab and no request', (
    tester,
  ) async {
    dotenv.testLoad(fileInput: 'LEARN_TAB_ENABLED=false\n');
    canCreate = true;
    reels.reels = [_video('r1')];
    await pump(tester, justWatched: 'r1');

    expect(tabLabels(tester), isNot(contains(l10n.group_tab_learn)));
    expect(tabLabels(tester).first, l10n.group_tab_posts);
    expect(reels.requests, isEmpty);
    await unmount(tester);
  });

  testWidgets('a failed reel list adds no tab for a reader', (tester) async {
    reels.failWith = const NetworkException('offline');
    await pump(tester);
    expect(tabLabels(tester), isNot(contains(l10n.group_tab_learn)));
    await unmount(tester);
  });

  testWidgets('the grid shows a tile per reel, newest first', (tester) async {
    reels.reels = [for (var i = 0; i < 3; i++) _video('r$i')];
    await pump(tester);
    await tester.tap(find.text(l10n.group_tab_learn));
    await tester.pumpAndSettle();

    final tiles = tester.widgetList<ReelGridTile>(find.byType(ReelGridTile));
    expect([for (final t in tiles) t.reel.id], ['r0', 'r1', 'r2']);
    expect(find.text(l10n.learn_just_watched), findsNothing);
    await unmount(tester);
  });

  testWidgets('opened from Learn, it starts on Learn and marks the reel', (
    tester,
  ) async {
    reels.reels = [_video('r0'), _video('r1'), _video('r2')];
    await pump(tester, justWatched: 'r1');

    final learnIndex = tabLabels(tester).indexOf(l10n.group_tab_learn);
    expect(tabController(tester).index, learnIndex);
    final marked = tester.widget<ReelGridTile>(
      find.ancestor(
        of: find.text(l10n.learn_just_watched),
        matching: find.byType(ReelGridTile),
      ),
    );
    expect(marked.reel.id, 'r1');
    expect(find.text(l10n.learn_just_watched), findsOneWidget);
    await unmount(tester);
  });

  testWidgets('the grid pages on as it scrolls', (tester) async {
    reels.reels = [for (var i = 0; i < 30; i++) _video('r$i')];
    await pump(tester, justWatched: 'r0');
    expect(reels.requests, [0]);

    for (var i = 0; i < 6; i++) {
      await tester.drag(
        find.byType(ReelGridTile).first,
        const Offset(0, -1500),
      );
      await tester.pumpAndSettle();
    }
    await tester.pumpAndSettle();
    expect(reels.requests, [0, 21]);
    await unmount(tester);
  });

  /// A phone-sized screen, where the open profile header pushes the grid's
  /// third row below the fold.
  void usePhone(WidgetTester tester) {
    tester.view.physicalSize = const Size(1170, 2532);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
  }

  Finder tileOf(String id) => find.byWidgetPredicate(
    (w) => w is ReelGridTile && w.reel.id == id,
  );

  /// Wholly inside the tab's part of the page: under the pinned tabs, above
  /// the page's bottom.
  bool onScreen(WidgetTester tester, String id) {
    if (tileOf(id).evaluate().isEmpty) return false;
    final tile = tester.getRect(tileOf(id));
    final tabs = tester.getRect(find.byType(TabBar));
    final page = tester.getRect(find.byType(NestedScrollView));
    return tile.top >= tabs.bottom - 0.5 && tile.bottom <= page.bottom + 0.5;
  }

  group('just watched', () {
    testWidgets('a reel below the open header is brought on screen', (
      tester,
    ) async {
      usePhone(tester);
      reels.reels = [for (var i = 0; i < 9; i++) _video('r$i')];
      // Without the reveal, its row is below the fold under the header.
      await pump(tester);
      await tester.tap(find.text(l10n.group_tab_learn));
      await tester.pumpAndSettle();
      expect(onScreen(tester, 'r6'), isFalse);
      await unmount(tester);

      await pump(tester, justWatched: 'r6');
      expect(onScreen(tester, 'r6'), isTrue);
      expect(find.text(l10n.learn_just_watched), findsOneWidget);
      await unmount(tester);
    });

    testWidgets('a reel past the first page is paged to and shown', (
      tester,
    ) async {
      usePhone(tester);
      reels.reels = [for (var i = 0; i < 30; i++) _video('r$i')];
      await pump(tester, justWatched: 'r25');

      expect(reels.requests, [0, 21]);
      expect(onScreen(tester, 'r25'), isTrue);
      expect(find.text(l10n.learn_just_watched), findsOneWidget);
      await unmount(tester);
    });

    testWidgets('pages at most three more, then leaves the grid be', (
      tester,
    ) async {
      usePhone(tester);
      reels.reels = [for (var i = 0; i < 120; i++) _video('r$i')];
      await pump(tester, justWatched: 'r110');

      expect(reels.requests, [0, 21, 42, 63]);
      expect(onScreen(tester, 'r0'), isTrue);
      expect(find.text(l10n.learn_just_watched), findsNothing);
      await unmount(tester);
    });

    testWidgets('coming back to the tab does not jump to it again', (
      tester,
    ) async {
      usePhone(tester);
      reels.reels = [for (var i = 0; i < 21; i++) _video('r$i')];
      await pump(tester, justWatched: 'r18');
      expect(onScreen(tester, 'r18'), isTrue);

      // Back to the top of the grid, then away and back.
      for (var i = 0; i < 4; i++) {
        await tester.dragFrom(const Offset(195, 600), const Offset(0, 900));
        await tester.pumpAndSettle();
      }
      expect(tileOf('r0'), findsOneWidget);
      await tester.tap(find.text(l10n.group_tab_members));
      await tester.pumpAndSettle();
      await tester.tap(find.text(l10n.group_tab_learn));
      await tester.pumpAndSettle();

      expect(tileOf('r0'), findsOneWidget);
      expect(tileOf('r18'), findsNothing);
      await unmount(tester);
    });
  });

  testWidgets('after a failed page, only Retry asks again', (tester) async {
    reels.reels = [for (var i = 0; i < 30; i++) _video('r$i')];
    reels
      ..failWith = const NetworkException('offline')
      ..failFromSkip = 21;
    await pump(tester);
    await tester.tap(find.text(l10n.group_tab_learn));
    await tester.pumpAndSettle();

    for (var i = 0; i < 8; i++) {
      await tester.dragFrom(const Offset(195, 500), const Offset(0, -1500));
      await tester.pumpAndSettle();
    }
    expect(reels.requests, [0, 21]);

    await tester.tap(find.text(l10n.learn_retry));
    await tester.pumpAndSettle();
    expect(reels.requests, [0, 21, 21]);
    await unmount(tester);
  });

  group('ReelGridTile', () {
    Future<void> pumpTile(WidgetTester tester, Reel reel) async {
      await tester.pumpWidget(
        MaterialApp(
          locale: const Locale('en'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Center(
            child: SizedBox(
              width: 120,
              height: 213,
              child: ReelGridTile(reel: reel, onTap: () {}),
            ),
          ),
        ),
      );
    }

    testWidgets('shows no view count when the server sends none', (
      tester,
    ) async {
      await pumpTile(tester, _video('r1'));
      expect(find.byKey(const Key('reel_grid_tile_views')), findsNothing);
      expect(find.byKey(const Key('reel_grid_tile_stack')), findsNothing);
    });

    testWidgets('a video with no cover shows a placeholder', (tester) async {
      await pumpTile(tester, _video('r1'));
      expect(find.byKey(const Key('reel_grid_tile_placeholder')), findsOne);
    });

    testWidgets('shows a compact view count when it has one', (tester) async {
      await pumpTile(tester, _video('r1', views: 1200));
      expect(find.byKey(const Key('reel_grid_tile_views')), findsOneWidget);
      expect(find.text('1.2K'), findsOneWidget);
    });
  });
}
