import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_pecha/core/analytics/analytics_providers.dart';
import 'package:flutter_pecha/core/analytics/no_op_analytics_service.dart';
import 'package:flutter_pecha/core/constants/app_assets.dart';
import 'package:flutter_pecha/core/error/failures.dart';
import 'package:flutter_pecha/core/l10n/generated/app_localizations.dart';
import 'package:flutter_pecha/features/auth/presentation/providers/auth_notifier.dart';
import 'package:flutter_pecha/features/auth/presentation/providers/state_providers.dart';
import 'package:flutter_pecha/features/auth/presentation/state/auth_state.dart';
import 'package:flutter_pecha/features/auth/presentation/widgets/login_drawer.dart';
import 'package:flutter_pecha/features/connect/domain/entities/connect_post.dart';
import 'package:flutter_pecha/features/connect/domain/entities/connect_post_comment.dart';
import 'package:flutter_pecha/features/connect/domain/entities/connect_post_liker.dart';
import 'package:flutter_pecha/features/connect/domain/repositories/connect_repository.dart';
import 'package:flutter_pecha/features/connect/presentation/providers/connect_post_comments_providers.dart';
import 'package:flutter_pecha/features/connect/presentation/providers/connect_providers.dart';
import 'package:flutter_pecha/features/connect/presentation/providers/connect_signal_providers.dart';
import 'package:flutter_pecha/features/connect/presentation/screens/connect_post_detail_screen.dart';
import 'package:flutter_pecha/features/connect/presentation/widgets/connect_post_card.dart';
import 'package:flutter_pecha/features/connect/presentation/widgets/connect_post_likers_sheet.dart';
import 'package:flutter_pecha/features/connect/presentation/widgets/connect_post_media_viewer.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';

class _Auth extends StateNotifier<AuthState> implements AuthNotifier {
  _Auth({required bool signedIn})
    : super(AuthState(isLoggedIn: signedIn, isGuest: !signedIn));

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _Comments extends StateNotifier<ConnectPostCommentsState>
    implements ConnectPostCommentsNotifier {
  _Comments() : super(const ConnectPostCommentsState());

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _Repo extends Fake implements ConnectRepository {
  final calls = <String>[];

  /// Holds the like's reply until completed.
  Completer<void>? heldLike;
  bool empty = false;

  @override
  Future<Either<Failure, void>> likePost(String postId) async {
    calls.add('like');
    await heldLike?.future;
    return const Right(null);
  }

  @override
  Future<Either<Failure, ConnectPostLikersPage>> getPostLikers({
    required String postId,
    int skip = 0,
    int limit = 20,
  }) async {
    calls.add('likers:$postId');
    if (empty) {
      return Right(
        ConnectPostLikersPage(
          likers: const [],
          skip: skip,
          limit: limit,
          total: 0,
        ),
      );
    }
    return Right(
      ConnectPostLikersPage(
        likers: const [
          ConnectPostLiker(
            userId: 'u1',
            user: ConnectPostCommentUser(
              userDisplayName: 'Pema Lhamo',
              email: '',
            ),
          ),
        ],
        skip: skip,
        limit: limit,
        total: 1,
      ),
    );
  }
}

void main() {
  late _Repo repo;
  setUp(() => repo = _Repo());

  ConnectPost post(int likes) => ConnectPost(
    id: 'a',
    groupId: 'g',
    caption: 'hello',
    status: 'PUBLISHED',
    creatorName: '',
    groupName: 'Group',
    likeCount: likes,
  );

  final surfaces = <String, Widget Function(ConnectPost)>{
    'card': (p) => ConnectPostCard(post: p),
    'detail':
        (p) => SizedBox(
          height: 500,
          child: ConnectPostDetailPanel(postId: p.id, initialPost: p),
        ),
    'viewer':
        (p) => ColoredBox(
          color: Colors.black,
          child: ConnectPostMediaViewerActions(post: p),
        ),
  };

  Future<void> pump(
    WidgetTester tester,
    Widget child, {
    bool signedIn = true,
  }) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          analyticsServiceProvider.overrideWithValue(
            const NoOpAnalyticsService(),
          ),
          authProvider.overrideWith((ref) => _Auth(signedIn: signedIn)),
          connectRepositoryProvider.overrideWithValue(repo),
          connectPostCommentsProvider.overrideWith((ref, id) => _Comments()),
          postCommentsSignalProvider.overrideWith((ref, key) {}),
        ],
        child: MaterialApp(
          locale: const Locale('en'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(body: child),
        ),
      ),
    );
    await tester.pump();
  }

  Future<void> settle(WidgetTester tester) async {
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
  }

  for (final entry in surfaces.entries) {
    group(entry.key, () {
      testWidgets('the like count opens the list', (tester) async {
        await pump(tester, entry.value(post(7)));
        await tester.tap(find.text('7'));
        await settle(tester);

        expect(find.byType(ConnectPostLikersSheet), findsOneWidget);
        expect(find.text('Pema Lhamo'), findsOneWidget);
        expect(find.text('Likes · 1'), findsOneWidget);
        expect(repo.calls, ['likers:a']);
      });

      testWidgets('the heart still likes', (tester) async {
        await pump(tester, entry.value(post(7)));
        await tester.tap(find.byIcon(AppAssets.heart));
        await settle(tester);

        expect(repo.calls, ['like']);
        expect(find.byType(ConnectPostLikersSheet), findsNothing);
      });

      testWidgets('a guest gets the login drawer', (tester) async {
        await pump(tester, entry.value(post(7)), signedIn: false);
        await tester.tap(find.text('7'));
        await settle(tester);

        expect(find.byType(LoginDrawer), findsOneWidget);
        expect(repo.calls, isEmpty);
      });
    });
  }

  for (final entry in surfaces.entries) {
    testWidgets('${entry.key}: counts of 0 are not drawn', (tester) async {
      await pump(tester, entry.value(post(0)));

      expect(find.byIcon(AppAssets.heart), findsOneWidget);
      expect(find.text('0'), findsNothing);
    });

    testWidgets('${entry.key}: the list waits for a like being sent', (
      tester,
    ) async {
      final like = repo.heldLike = Completer<void>();
      await pump(tester, entry.value(post(0)));
      await tester.tap(find.byIcon(AppAssets.heart));
      await tester.pump();
      await tester.tap(find.text('1'));
      await settle(tester);
      expect(find.byType(ConnectPostLikersSheet), findsOneWidget);
      expect(repo.calls, ['like']);

      like.complete();
      await settle(tester);
      expect(repo.calls, ['like', 'likers:a']);
      expect(find.text('Pema Lhamo'), findsOneWidget);
    });
  }

  testWidgets('a list with no one in it says so', (tester) async {
    repo.empty = true;
    await pump(tester, ConnectPostCard(post: post(2)));
    await tester.tap(find.text('2'));
    await settle(tester);

    expect(find.text('No likes yet'), findsOneWidget);
    expect(find.text('Likes'), findsOneWidget);
  });

  testWidgets('the viewer keeps the count 4px from the heart', (tester) async {
    await pump(tester, surfaces['viewer']!(post(7)));
    final heart = tester.getRect(find.byIcon(AppAssets.heart));
    expect(tester.getRect(find.text('7')).left - heart.right, 4);
  });

  testWidgets('a zero count likes instead of opening an empty list', (
    tester,
  ) async {
    await pump(tester, ConnectPostCard(post: post(0)));
    await tester.tap(find.byIcon(AppAssets.heart));
    await settle(tester);

    expect(repo.calls, ['like']);
    expect(find.byType(ConnectPostLikersSheet), findsNothing);
  });
}
