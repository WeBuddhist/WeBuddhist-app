import 'dart:async';

import 'package:fpdart/fpdart.dart' hide State;
import 'package:flutter/widgets.dart';
import 'package:flutter_pecha/core/analytics/analytics_providers.dart';
import 'package:flutter_pecha/core/config/locale/content_language_analytics.dart';
import 'package:flutter_pecha/core/config/locale/locale_notifier.dart';
import 'package:flutter_pecha/core/config/router/app_router.dart';
import 'package:flutter_pecha/core/deep_linking/space_entry_coordinator.dart';
import 'package:flutter_pecha/core/deep_linking/space_entry_link.dart';
import 'package:flutter_pecha/core/error/failures.dart';
import 'package:flutter_pecha/features/auth/presentation/providers/auth_notifier.dart';
import 'package:flutter_pecha/features/auth/presentation/providers/state_providers.dart';
import 'package:flutter_pecha/features/auth/presentation/state/auth_state.dart';
import 'package:flutter_pecha/features/group_profile/domain/entities/group_event.dart';
import 'package:flutter_pecha/features/group_profile/domain/repositories/group_profile_repository.dart';
import 'package:flutter_pecha/features/group_profile/presentation/providers/group_profile_providers.dart';
import 'package:flutter_pecha/features/onboarding/application/event_tradition_service.dart';
import 'package:flutter_pecha/features/onboarding/application/onboarding_notifier.dart';
import 'package:flutter_pecha/features/onboarding/application/onboarding_provider.dart';
import 'package:flutter_pecha/features/onboarding/application/onboarding_state.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

import '../analytics/recording_analytics_service.dart';

class _Auth extends StateNotifier<AuthState> implements AuthNotifier {
  _Auth()
    : super(const AuthState(isLoggedIn: true, hasCompletedOnboarding: false));

  @override
  void markOnboardingCompleted() =>
      state = state.copyWith(hasCompletedOnboarding: true);

  void become(AuthState next) => state = next;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _Onboarding extends StateNotifier<OnboardingState>
    implements OnboardingNotifier {
  _Onboarding(this._auth) : super(OnboardingState.initial());

  final _Auth _auth;
  int submits = 0;

  @override
  Future<bool> submitPreferences() async {
    submits++;
    _auth.markOnboardingCompleted();
    return true;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _Traditions implements EventTraditionService {
  bool saves = true;
  int calls = 0;

  @override
  Future<bool> saveEventTradition(GroupEvent event) async {
    calls++;
    return saves;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _Repo implements GroupProfileRepositoryInterface {
  final details = <String, Completer<Either<Failure, GroupEvent>>>{};
  Either<Failure, void> joinResult = const Right(null);
  final joined = <String>[];

  Completer<Either<Failure, GroupEvent>> detail(String id) =>
      details.putIfAbsent(id, Completer.new);

  @override
  Future<Either<Failure, GroupEvent>> getGroupEventDetail(
    String eventId, {
    required String language,
  }) => detail(eventId).future;

  @override
  Future<Either<Failure, void>> joinGroupEvent(
    String eventId, {
    GroupEventParticipationType? participationType,
  }) async {
    joined.add(eventId);
    return joinResult;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FixedContentLanguage extends StateNotifier<String>
    implements ContentLanguageNotifier {
  _FixedContentLanguage() : super('en');

  final applied = <String>[];

  @override
  Future<void> setContentLanguage(
    String code, {
    ContentLanguageSource? source,
  }) async => applied.add(code);

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

/// An event with no space to join first, so joining is one repository call.
GroupEvent _event(String id) =>
    GroupEvent(id: id, groupId: '', traditionCode: 'nyingma');

const _link1 = SpaceEntryLink(eventId: 'e1', spaceId: 's1');
const _link2 = SpaceEntryLink(eventId: 'e2', spaceId: 's2');

void main() {
  late _Auth auth;
  late _Onboarding onboarding;
  late _Traditions traditions;
  late _Repo repo;
  late ProviderContainer container;
  late SpaceEntryCoordinator coordinator;
  late _FixedContentLanguage contentLanguage;

  setUp(() {
    auth = _Auth();
    onboarding = _Onboarding(auth);
    traditions = _Traditions();
    repo = _Repo();
    contentLanguage = _FixedContentLanguage();
    container = ProviderContainer(
      overrides: [
        authProvider.overrideWith((ref) => auth),
        onboardingProvider.overrideWith((ref) => onboarding),
        eventTraditionServiceProvider.overrideWithValue(traditions),
        groupProfileRepositoryProvider.overrideWithValue(repo),
        contentLanguageProvider.overrideWith((ref) => contentLanguage),
        analyticsServiceProvider.overrideWithValue(RecordingAnalyticsService()),
        appRouterProvider.overrideWithValue(
          GoRouter(
            routes: [GoRoute(path: '/', builder: (_, __) => const SizedBox())],
          ),
        ),
      ],
    );
    coordinator = SpaceEntryCoordinator(container)..attach();
  });

  tearDown(() {
    coordinator.dispose();
    container.dispose();
  });

  SpaceEntryLink? pending() => container.read(pendingSpaceEntryProvider);

  Future<void> settle() => Future<void>.delayed(Duration.zero);

  group('a new account is onboarded only once the event stands in', () {
    test('when the event is joined and its tradition saved', () async {
      coordinator.prepare(_link1);
      repo.detail('e1').complete(Right(_event('e1')));
      await settle();

      expect(repo.joined, ['e1']);
      expect(traditions.calls, 1);
      expect(onboarding.submits, 1);
      expect(pending(), isNull);
      // The event page goes on to the live session.
      expect(container.read(spaceEntryJoinedProvider), 'e1');
    });

    test('not when the event fails to load', () async {
      coordinator.prepare(_link1);
      repo.detail('e1').complete(const Left(NetworkFailure('offline')));
      await settle();

      expect(container.read(spaceEntryJoinedProvider), isNull);
      expect(onboarding.submits, 0);
      expect(auth.state.hasCompletedOnboarding, isFalse);
      expect(pending(), isNull);
    });

    test('not when joining the event fails', () async {
      repo.joinResult = const Left(ServerFailure('down'));
      coordinator.prepare(_link1);
      repo.detail('e1').complete(Right(_event('e1')));
      await settle();

      expect(repo.joined, ['e1']);
      expect(container.read(spaceEntryJoinedProvider), isNull);
      expect(onboarding.submits, 0);
    });

    test('not when saving the tradition fails', () async {
      traditions.saves = false;
      coordinator.prepare(_link1);
      repo.detail('e1').complete(Right(_event('e1')));
      await settle();

      expect(onboarding.submits, 0);
    });
  });

  test(
    'a guest who signs in with a new account keeps their language',
    () async {
      auth.become(const AuthState(isLoggedIn: true, isGuest: true));
      const link = SpaceEntryLink(eventId: 'e1', spaceId: 's1', language: 'bo');
      expect(coordinator.prepare(link), isFalse);
      expect(pending(), link);

      auth.become(
        const AuthState(isLoggedIn: true, hasCompletedOnboarding: false),
      );
      repo.detail('e1').complete(Right(_event('e1')));
      await settle();

      expect(contentLanguage.applied, isEmpty);
      expect(repo.joined, ['e1']);
      expect(traditions.calls, 1);
      expect(onboarding.submits, 1);
      expect(pending(), isNull);
    },
  );

  test('a second link during set-up is set up after the first', () async {
    coordinator.prepare(_link1);
    coordinator.prepare(_link2);
    expect(pending(), _link2);

    repo.detail('e1').complete(Right(_event('e1')));
    await settle();
    // The first set-up is over; the second link is still there and loading.
    expect(pending(), _link2);
    expect(repo.details.keys, contains('e2'));

    repo.detail('e2').complete(Right(_event('e2')));
    await settle();

    expect(repo.joined, ['e1', 'e2']);
    // Onboarding was done by the first link; the second joins as a
    // returning account.
    expect(onboarding.submits, 1);
    expect(pending(), isNull);
  });
}
