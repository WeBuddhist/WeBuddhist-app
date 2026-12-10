import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_pecha/core/analytics/analytics_providers.dart';
import 'package:flutter_pecha/core/analytics/no_op_analytics_service.dart';
import 'package:flutter_pecha/core/constants/app_assets.dart';
import 'package:flutter_pecha/core/config/locale/locale_notifier.dart';
import 'package:flutter_pecha/core/error/failures.dart';
import 'package:flutter_pecha/core/l10n/generated/app_localizations.dart';
import 'package:flutter_pecha/core/widgets/error_state_widget.dart';
import 'package:flutter_pecha/features/auth/presentation/providers/auth_notifier.dart';
import 'package:flutter_pecha/features/auth/presentation/providers/state_providers.dart';
import 'package:flutter_pecha/features/auth/presentation/state/auth_state.dart';
import 'package:flutter_pecha/features/connect/domain/entities/connect_post.dart';
import 'package:flutter_pecha/features/connect/domain/repositories/connect_repository.dart';
import 'package:flutter_pecha/features/connect/presentation/providers/connect_post_comments_providers.dart';
import 'package:flutter_pecha/features/connect/presentation/providers/connect_post_like_actions.dart';
import 'package:flutter_pecha/features/connect/presentation/providers/connect_providers.dart';
import 'package:flutter_pecha/features/connect/presentation/providers/connect_signal_providers.dart';
import 'package:flutter_pecha/features/connect/presentation/screens/connect_post_detail_screen.dart';
import 'package:flutter_pecha/features/connect/presentation/widgets/connect_comment_composer.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';

class _Auth extends StateNotifier<AuthState> implements AuthNotifier {
  _Auth() : super(const AuthState(isLoggedIn: true));

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _ContentLanguage extends StateNotifier<String>
    implements ContentLanguageNotifier {
  _ContentLanguage() : super('en');

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _Comments extends StateNotifier<ConnectPostCommentsState>
    implements ConnectPostCommentsNotifier {
  _Comments() : super(const ConnectPostCommentsState());

  @override
  Future<bool> submitComment({
    required String text,
    String? parentCommentId,
  }) async => true;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

/// Saves every like at once, as the server would.
class _LikeActions extends Fake implements ConnectPostLikeActions {
  @override
  void syncPost(
    ConnectPost post, {
    required bool includeUnfollowed,
    String? groupId,
  }) {}

  @override
  ConnectPendingPostLike? pendingLike(String postId) => null;

  @override
  Future<ConnectPostLikeResult> toggleLike({
    required ConnectPost post,
    required bool wasLiked,
    required int optimisticLikeCount,
    required bool includeUnfollowed,
    String? groupId,
    required String surface,
  }) async => ConnectPostLikeResult.success(
    post.copyWith(likedByMe: !wasLiked, likeCount: optimisticLikeCount),
  );
}

class _Repo extends Fake implements ConnectRepository {
  int postCalls = 0;
  Failure? failure;

  /// Holds the reply until completed, to look at the loading state.
  Completer<void>? held;

  /// What the server says about the reader's own like.
  bool likedByMe = false;

  @override
  Future<Either<Failure, ConnectPost>> getPost({
    required String postId,
    String? translationLanguage,
  }) async {
    postCalls++;
    await held?.future;
    if (failure != null) return Left(failure!);
    return Right(
      ConnectPost(
        id: postId,
        groupId: 'g1',
        groupName: 'Sera Monastery',
        caption: 'Morning prayers',
        status: 'PUBLISHED',
        creatorName: 'Tenzin',
        likeCount: 4,
        likedByMe: likedByMe,
      ),
    );
  }
}

void main() {
  late _Repo repo;
  late _ContentLanguage language;
  final signals = <String>[];

  setUp(() {
    repo = _Repo();
    language = _ContentLanguage();
    signals.clear();
  });

  Future<void> pump(WidgetTester tester, {ConnectPost? initialPost}) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          analyticsServiceProvider.overrideWithValue(
            const NoOpAnalyticsService(),
          ),
          authProvider.overrideWith((ref) => _Auth()),
          contentLanguageProvider.overrideWith((ref) => language),
          connectPostLikeActionsProvider.overrideWithValue(_LikeActions()),
          connectRepositoryProvider.overrideWithValue(repo),
          connectPostCommentsProvider.overrideWith((ref, id) => _Comments()),
          postCommentsSignalProvider.overrideWith((ref, key) {
            signals.add(key.groupId);
          }),
        ],
        child: MaterialApp(
          locale: const Locale('en'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: ConnectPostDetailScreen(postId: 'p1', initialPost: initialPost),
        ),
      ),
    );
    await tester.pump();
  }

  testWidgets('opened with only an id, it loads and shows the post', (
    tester,
  ) async {
    repo.held = Completer<void>();
    await pump(tester);

    // Still loading: no blank card with the "Space" placeholder.
    expect(find.text('Space'), findsNothing);
    expect(find.text('Sera Monastery'), findsNothing);
    // A comment sent now would push the empty post into the feeds.
    expect(find.byType(ConnectCommentComposer), findsNothing);

    repo.held!.complete();
    await tester.pump();
    await tester.pump();

    expect(find.text('Sera Monastery'), findsOneWidget);
    expect(find.text('Morning prayers'), findsOneWidget);
    expect(find.text('4'), findsOneWidget);
    expect(find.byType(ConnectCommentComposer), findsOneWidget);
    expect(repo.postCalls, 1);
    // The live comments signal needs the group, known only after the load.
    expect(signals, ['g1']);
  });

  testWidgets('a deleted post says so and offers no comment box', (
    tester,
  ) async {
    repo.failure = const NotFoundFailure('Groups not found');
    await pump(tester);
    await tester.pump();

    expect(find.text('This post is no longer available'), findsOneWidget);
    expect(find.byType(ConnectCommentComposer), findsNothing);
    expect(find.byType(ErrorStateWidget), findsNothing);
  });

  testWidgets('a failed load can be retried', (tester) async {
    repo.failure = const NetworkFailure('No internet connection');
    await pump(tester);
    await tester.pump();

    expect(find.byType(ErrorStateWidget), findsOneWidget);
    expect(find.byType(ConnectCommentComposer), findsNothing);

    repo.failure = null;
    await tester.tap(find.byType(ElevatedButton));
    await tester.pump();
    await tester.pump();

    expect(find.text('Sera Monastery'), findsOneWidget);
    expect(find.byType(ErrorStateWidget), findsNothing);
    expect(repo.postCalls, 2);
  });

  testWidgets('a like made during a reload survives the older answer', (
    tester,
  ) async {
    await pump(tester);
    await tester.pump();
    expect(find.text('4'), findsOneWidget);

    // The reload leaves, then the like is saved, then the reload's answer
    // (still showing 4 likes) comes back.
    repo.held = Completer<void>();
    language.state = 'bo';
    await tester.pump();
    expect(repo.postCalls, 2);

    await tester.tap(find.byIcon(AppAssets.heart));
    await tester.pump();
    await tester.pump();
    expect(find.text('5'), findsOneWidget);

    repo.held!.complete();
    await tester.pump();
    await tester.pump();

    expect(find.text('5'), findsOneWidget);
    expect(find.text('4'), findsNothing);
  });

  testWidgets('a failed reload does not bring back the older post', (
    tester,
  ) async {
    await pump(tester);
    await tester.pump();

    await tester.tap(find.byIcon(AppAssets.heart));
    await tester.pump();
    await tester.pump();
    expect(find.text('5'), findsOneWidget);

    // The reload fails; its value is still the post from before the like.
    repo.failure = const NetworkFailure('No internet connection');
    language.state = 'bo';
    await tester.pump();
    await tester.pump();
    expect(repo.postCalls, 2);

    expect(find.text('5'), findsOneWidget);
    expect(find.byIcon(AppAssets.heartFill), findsOneWidget);
    expect(find.byType(ErrorStateWidget), findsNothing);
    expect(find.byType(ConnectCommentComposer), findsOneWidget);
  });

  testWidgets('a comment made during a reload keeps the loaded like state', (
    tester,
  ) async {
    await pump(tester);
    await tester.pump();
    expect(find.byIcon(AppAssets.heart), findsOneWidget);

    // The reload (as after a sign-in) will say this reader already liked
    // the post; a comment is saved while it is on the way.
    repo.held = Completer<void>();
    repo.likedByMe = true;
    language.state = 'bo';
    await tester.pump();

    await tester.enterText(find.byType(TextField), 'thank you');
    await tester.pump();
    await tester.tap(find.byIcon(Icons.arrow_upward_rounded));
    await tester.pump();
    await tester.pump();
    expect(find.text('1'), findsOneWidget);

    repo.held!.complete();
    await tester.pump();
    await tester.pump();

    expect(find.byIcon(AppAssets.heartFill), findsOneWidget);
    expect(find.byIcon(AppAssets.heart), findsNothing);
    expect(find.text('1'), findsOneWidget);
  });

  testWidgets('opened with its post, it does not load it again', (
    tester,
  ) async {
    await pump(
      tester,
      initialPost: const ConnectPost(
        id: 'p1',
        groupId: 'g1',
        groupName: 'From the feed',
        caption: 'hello',
        status: 'PUBLISHED',
        creatorName: '',
      ),
    );

    expect(find.text('From the feed'), findsOneWidget);
    expect(repo.postCalls, 0);
  });
}
