import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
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
import 'package:flutter_pecha/features/group_profile/domain/entities/group_profile.dart';
import 'package:flutter_pecha/features/group_profile/domain/repositories/group_post_repository.dart';
import 'package:flutter_pecha/features/group_profile/presentation/providers/group_post_providers.dart';
import 'package:flutter_pecha/features/group_profile/presentation/providers/group_profile_providers.dart';
import 'package:flutter_pecha/features/group_profile/presentation/widgets/group_profile_body.dart';
import 'package:flutter_pecha/features/learn/presentation/providers/reels_providers.dart';
import 'package:flutter_pecha/features/mala/domain/entities/mala_request.dart';
import 'package:flutter_pecha/features/mala/domain/entities/space_mala.dart';
import 'package:flutter_pecha/features/mala/presentation/providers/space_malas_providers.dart';
import 'package:flutter_pecha/features/mala/presentation/widgets/space_malas_section.dart';
import 'package:flutter_pecha/features/practice/domain/entities/chant_book.dart';
import 'package:flutter_pecha/features/practice/presentation/providers/chants_page_providers.dart';
import 'package:flutter_pecha/features/practice/presentation/providers/space_chant_book_admin_providers.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_pecha/features/group_profile/domain/entities/group_practice.dart';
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
  List<String> practices = const [];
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
  }) async => {
    'practices': [
      for (final name in practices) {'type': 'SERIES', 'group_name': name},
    ],
    'total': practices.length,
    'skip': 0,
    'limit': 20,
  };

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

GroupProfile _spaceIn(String traditionCode) => GroupProfile(
  id: 'g1',
  title: 'Semkyed',
  groupType: GroupType.community,
  isPublic: true,
  isFollowing: true,
  joinerCount: 2,
  traditionCode: traditionCode,
);

const _followKey = GroupFollowKey(
  groupId: 'g1',
  groupType: GroupType.community,
);

void main() {
  late _FakeRemote remote;
  late ProviderContainer container;
  late List<SpaceMala> malas;
  late List<MalaRequest> requests;
  late String? role;
  late int malaReads;
  late int requestReads;

  setUp(() {
    remote = _FakeRemote();
    malas = const [];
    requests = const [];
    role = null;
    malaReads = 0;
    requestReads = 0;
    container = ProviderContainer(
      overrides: [
        spaceMalasProvider.overrideWith((ref, groupId) async {
          malaReads++;
          return Right(malas);
        }),
        spaceMalaRequestsInReviewProvider.overrideWith((ref, groupId) async {
          requestReads++;
          return Right(requests);
        }),
        spaceChantBooksForEditorsProvider.overrideWith(
          (ref, spaceId) async => const Right([]),
        ),
        chantBooksOfSpaceProvider.overrideWith(
          (ref, spaceId) async => const Right(SpaceChantBooks.empty),
        ),
        authProvider.overrideWith((ref) => _SignedInAuth()),
        userProvider.overrideWith((ref) => _NoUser()),
        contentLanguageProvider.overrideWith((ref) => _FixedContentLanguage()),
        analyticsServiceProvider.overrideWithValue(_NoopAnalytics()),
        reelsRemoteDatasourceProvider.overrideWithValue(
          FakeSpaceReelsDatasource(),
        ),
        groupProfileRepositoryProvider.overrideWithValue(
          GroupProfileRepositoryImpl(
            remote: remote,
            store: FakeScreenCacheStore(),
          ),
        ),
        groupMyPermissionProvider.overrideWith(
          () => GroupMyPermissionNotifier(
            (ref, groupId, bind) => GroupPostPermission(
              groupId: groupId,
              role: role,
              canCreateContent: role != null,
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
  });

  Future<void> pump(
    WidgetTester tester, {
    GroupProfile profile = _profile,
  }) async {
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp(
          locale: const Locale('en'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(
            body: GroupProfileBody(profile: profile, isDark: false),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  // The body schedules work from deactivate; unmount it inside the test so
  // that timer fires before the framework checks for leaks.
  Future<void> unmount(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(milliseconds: 1));
  }

  testWidgets('Members as the only tab counts as active without a swipe', (
    tester,
  ) async {
    remote.members = ['Tenzin Delek', 'Tashi Dolma'];
    await pump(tester);

    expect(container.read(groupMembersTabActiveProvider('g1')), isTrue);
    expect(find.text('Tenzin Delek'), findsOneWidget);
    await unmount(tester);
  });

  testWidgets('a member sees no malas and no Practices tab', (
    tester,
  ) async {
    malas = const [SpaceMala(id: 'm1', title: 'Green Tara', text: 'x')];
    await pump(tester);

    final l10n = lookupAppLocalizations(const Locale('en'));
    expect(find.text(l10n.tab_practices), findsNothing);
    expect(find.byType(SpaceMalasSection), findsNothing);
    expect(find.text('Green Tara'), findsNothing);
    expect(malaReads, 0);
    expect(requestReads, 0);
    await unmount(tester);
  });

  testWidgets('a member sees the practices with no Malas section', (
    tester,
  ) async {
    remote.practices = ['Morning sit'];
    requests = const [
      MalaRequest(
        id: 'r1',
        spaceId: 'g1',
        status: MalaRequestStatus.inReview,
        name: 'Test Tara',
        beadsPerRound: 108,
      ),
    ];
    await pump(tester);

    final l10n = lookupAppLocalizations(const Locale('en'));
    await tester.tap(find.text(l10n.tab_practices));
    await tester.pumpAndSettle();
    expect(find.byType(SpaceMalasSection), findsNothing);
    expect(find.text('Test Tara'), findsNothing);
    expect(malaReads, 0);
    expect(requestReads, 0);
    await unmount(tester);
  });

  testWidgets('a space with no malas and no practices has no Practices', (
    tester,
  ) async {
    await pump(tester);

    final l10n = lookupAppLocalizations(const Locale('en'));
    expect(find.text(l10n.tab_practices), findsNothing);
    await unmount(tester);
  });

  testWidgets('admins see requests in review, not the space\'s malas', (
    tester,
  ) async {
    role = 'ADMIN';
    malas = const [SpaceMala(id: 'm1', title: 'Green Tara', text: 'x')];
    requests = const [
      MalaRequest(
        id: 'r1',
        spaceId: 'g1',
        status: MalaRequestStatus.inReview,
        name: 'Test Tara',
        beadsPerRound: 108,
      ),
    ];
    await pump(tester);

    final l10n = lookupAppLocalizations(const Locale('en'));
    await tester.tap(find.text(l10n.tab_practices));
    await tester.pumpAndSettle();
    expect(find.byType(SpaceMalasSection), findsOneWidget);
    expect(find.text('Test Tara'), findsOneWidget);
    expect(find.text('Green Tara'), findsNothing);
    expect(malaReads, 0);
    expect(requestReads, greaterThan(0));

    await tester.tap(find.text(l10n.space_practices_add));
    await tester.pumpAndSettle();
    expect(find.text(l10n.space_mala_request_row), findsOneWidget);
    await unmount(tester);
  });

  group('mala requests by tradition', () {
    const inReview = [
      MalaRequest(
        id: 'r1',
        spaceId: 'g1',
        status: MalaRequestStatus.inReview,
        name: 'Test Tara',
        beadsPerRound: 108,
      ),
    ];
    final l10n = lookupAppLocalizations(const Locale('en'));

    testWidgets('a Theravada space has no mala requests, even for admins', (
      tester,
    ) async {
      role = 'ADMIN';
      requests = inReview;
      await pump(tester, profile: _spaceIn('pali'));

      await tester.tap(find.text(l10n.tab_practices));
      await tester.pumpAndSettle();
      expect(find.byType(SpaceMalasSection), findsNothing);
      expect(find.text('Test Tara'), findsNothing);
      expect(malaReads, 0);
      expect(requestReads, 0);

      // The + sheet still adds practices, without "Request a new mala".
      await tester.tap(find.text(l10n.space_practices_add));
      await tester.pumpAndSettle();
      expect(find.text(l10n.space_practices_add_accumulator), findsOneWidget);
      expect(find.text(l10n.space_mala_request_row), findsNothing);
      await unmount(tester);
    });

    testWidgets('a Tibetan space shows admins their requests in review', (
      tester,
    ) async {
      role = 'ADMIN';
      requests = inReview;
      await pump(tester, profile: _spaceIn('tibetan'));

      await tester.tap(find.text(l10n.tab_practices));
      await tester.pumpAndSettle();
      expect(find.byType(SpaceMalasSection), findsOneWidget);
      expect(find.text('Test Tara'), findsOneWidget);
      expect(requestReads, greaterThan(0));

      await tester.tap(find.text(l10n.space_practices_add));
      await tester.pumpAndSettle();
      expect(find.text(l10n.space_mala_request_row), findsOneWidget);
      await unmount(tester);
    });
  });

  testWidgets('leaving refetches the members list in place', (tester) async {
    remote.members = ['Tenzin Delek', 'Tashi Dolma'];
    await pump(tester);
    final callsBefore = remote.memberCalls;

    remote.members = ['Tashi Dolma'];
    await container.read(groupFollowProvider(_followKey).notifier).unfollow();
    await tester.pumpAndSettle();

    expect(remote.memberCalls, greaterThan(callsBefore));
    expect(find.text('Tenzin Delek'), findsNothing);
    expect(find.text('Tashi Dolma'), findsOneWidget);
    await unmount(tester);
  });

  testWidgets('joining refetches the members list in place', (tester) async {
    remote.isMember = false;
    remote.members = ['Tashi Dolma'];
    await pump(tester);
    final callsBefore = remote.memberCalls;

    remote.members = ['Tenzin Delek', 'Tashi Dolma'];
    await container.read(groupFollowProvider(_followKey).notifier).follow();
    await tester.pumpAndSettle();

    expect(remote.memberCalls, greaterThan(callsBefore));
    expect(find.text('Tenzin Delek'), findsOneWidget);
    await unmount(tester);
  });
}
