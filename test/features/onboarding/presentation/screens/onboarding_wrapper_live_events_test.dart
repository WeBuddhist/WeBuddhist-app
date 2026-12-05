import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_pecha/core/error/failures.dart';
import 'package:flutter_pecha/core/l10n/generated/app_localizations.dart';
import 'package:flutter_pecha/features/group_profile/domain/entities/group_event.dart';
import 'package:flutter_pecha/features/group_profile/domain/repositories/group_profile_repository.dart';
import 'package:flutter_pecha/features/group_profile/presentation/providers/group_profile_providers.dart';
import 'package:flutter_pecha/features/onboarding/application/onboarding_notifier.dart';
import 'package:flutter_pecha/features/onboarding/application/onboarding_provider.dart';
import 'package:flutter_pecha/features/onboarding/application/tradition_selection_notifier.dart';
import 'package:flutter_pecha/features/onboarding/application/tradition_selection_provider.dart';
import 'package:flutter_pecha/features/onboarding/data/datasource/onboarding_remote_datasource.dart';
import 'package:flutter_pecha/features/onboarding/data/models/tradition_models.dart';
import 'package:flutter_pecha/features/onboarding/domain/entities/onboarding_preferences.dart'
    show OnboardingPreferences;
import 'package:flutter_pecha/features/onboarding/domain/repositories/onboarding_repository.dart';
import 'package:flutter_pecha/features/onboarding/domain/usecases/onboarding_usecases.dart';
import 'package:flutter_pecha/features/onboarding/presentation/providers/onboarding_live_events_provider.dart';
import 'package:flutter_pecha/features/onboarding/presentation/providers/onboarding_steps_provider.dart';
import 'package:flutter_pecha/features/onboarding/presentation/screens/onboarding_screen_5.dart';
import 'package:flutter_pecha/features/onboarding/presentation/screens/onboarding_screen_live_events.dart';
import 'package:flutter_pecha/features/onboarding/presentation/screens/onboarding_screen_tradition.dart';
import 'package:flutter_pecha/features/onboarding/presentation/screens/onboarding_wrapper.dart';
import 'package:flutter_pecha/features/onboarding/presentation/utils/onboarding_analytics.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';

import '../../../../core/analytics/recording_analytics_service.dart';

class _OnboardingRepository extends Fake implements OnboardingRepository {
  @override
  Future<Either<Failure, OnboardingPreferences?>> getPreferences() async =>
      const Right(null);

  @override
  Future<Either<Failure, OnboardingPreferences>> savePreferences(
    OnboardingPreferences preferences,
  ) async => Right(preferences);
}

class _TraditionDatasource extends OnboardingRemoteDatasource {
  _TraditionDatasource({required this.onSave}) : super(dio: Dio());

  final void Function() onSave;

  @override
  Future<List<TraditionPath>> fetchTraditionOnboardingPaths({
    required String language,
  }) async => const [
    TraditionPath(code: 'pali', title: 'Theravada', description: ''),
  ];

  @override
  Future<void> saveUserTradition(SaveTraditionRequest request) async =>
      onSave();
}

class _GroupProfileRepository extends Fake
    implements GroupProfileRepositoryInterface {}

void main() {
  const live = [
    GroupEvent(id: 'e1', groupId: 'g1', title: 'Act of kindness'),
  ];

  late List<String> log;

  setUp(() => log = []);

  Future<void> pumpWrapper(
    WidgetTester tester, {
    required List<GroupEvent> Function() liveEvents,
  }) async {
    final onboardingRepository = _OnboardingRepository();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          // Start on Tradition: the earlier pages need app services.
          onboardingStepsProvider.overrideWith(
            (ref, hasLiveEvents) => [
              OnboardingStep.tradition,
              if (hasLiveEvents) OnboardingStep.liveEvents,
              OnboardingStep.finish,
            ],
          ),
          onboardingProvider.overrideWith(
            (ref) => OnboardingNotifier(
              loadSavedPreferencesUseCase: LoadSavedPreferencesUseCase(
                onboardingRepository,
              ),
              saveOnboardingPreferencesUseCase:
                  SaveOnboardingPreferencesUseCase(onboardingRepository),
              completeOnboardingUseCase: CompleteOnboardingUseCase(
                onboardingRepository,
              ),
              clearOnboardingPreferencesUseCase:
                  ClearOnboardingPreferencesUseCase(onboardingRepository),
              analytics: OnboardingAnalytics(RecordingAnalyticsService()),
            ),
          ),
          onboardingAnalyticsProvider.overrideWithValue(
            OnboardingAnalytics(RecordingAnalyticsService()),
          ),
          traditionSelectionProvider.overrideWith(
            (ref) => TraditionSelectionNotifier(
              remoteDatasource: _TraditionDatasource(
                onSave: () => log.add('save'),
              ),
              language: 'en',
            ),
          ),
          onboardingLiveEventsProvider.overrideWith((ref) async {
            log.add('fetch');
            return liveEvents();
          }),
          groupProfileRepositoryProvider.overrideWithValue(
            _GroupProfileRepository(),
          ),
        ],
        child: MaterialApp(
          locale: const Locale('en'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: const OnboardingWrapper(),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  Future<void> continueFromTradition(WidgetTester tester) async {
    await tester.tap(find.text('Theravada'));
    await tester.pump();
    await tester.tap(find.byType(ElevatedButton));
    await tester.pumpAndSettle();
  }

  testWidgets('loads the list only after saving, then shows live events', (
    tester,
  ) async {
    await pumpWrapper(tester, liveEvents: () => live);
    expect(find.byType(OnboardingScreenTradition), findsOneWidget);
    expect(log, isEmpty);

    await continueFromTradition(tester);

    expect(log.take(2), ['save', 'fetch']);
    expect(find.byType(OnboardingScreenLiveEvents), findsOneWidget);
    expect(find.text('Act of kindness'), findsOneWidget);
    expect(find.byType(OnboardingScreen5), findsNothing);
  });

  testWidgets('with nothing live it goes straight to Finish', (tester) async {
    await pumpWrapper(tester, liveEvents: () => const []);

    await continueFromTradition(tester);

    expect(log, ['save', 'fetch']);
    expect(find.byType(OnboardingScreenLiveEvents), findsNothing);
    expect(find.byType(OnboardingScreen5), findsOneWidget);
  });
}
