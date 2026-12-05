import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_pecha/core/l10n/generated/app_localizations.dart';
import 'package:flutter_pecha/features/onboarding/application/tradition_selection_notifier.dart';
import 'package:flutter_pecha/features/onboarding/application/tradition_selection_provider.dart';
import 'package:flutter_pecha/features/onboarding/data/datasource/onboarding_remote_datasource.dart';
import 'package:flutter_pecha/features/onboarding/data/models/tradition_models.dart';
import 'package:flutter_pecha/features/onboarding/presentation/screens/onboarding_screen_tradition.dart';
import 'package:flutter_pecha/features/onboarding/presentation/utils/onboarding_analytics.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../../core/analytics/recording_analytics_service.dart';

class _FakeRemoteDatasource extends OnboardingRemoteDatasource {
  _FakeRemoteDatasource() : super(dio: Dio());

  final saved = <String>[];

  @override
  Future<List<TraditionPath>> fetchTraditionOnboardingPaths({
    required String language,
  }) async => const [
    TraditionPath(code: 'pali', title: 'Theravada', description: ''),
    TraditionPath(code: 'tibetan', title: 'Vajrayana', description: ''),
  ];

  @override
  Future<void> saveUserTradition(SaveTraditionRequest request) async {
    saved.add(request.traditionCode);
  }
}

void main() {
  late _FakeRemoteDatasource datasource;

  setUp(() => datasource = _FakeRemoteDatasource());

  Future<void> pumpScreen(
    WidgetTester tester, {
    required FutureOr<void> Function() onNext,
  }) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          traditionSelectionProvider.overrideWith(
            (ref) => TraditionSelectionNotifier(
              remoteDatasource: datasource,
              language: 'en',
            ),
          ),
          onboardingAnalyticsProvider.overrideWithValue(
            OnboardingAnalytics(RecordingAnalyticsService()),
          ),
        ],
        child: MaterialApp(
          locale: const Locale('en'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: OnboardingScreenTradition(onNext: onNext, onBack: () {}),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  ElevatedButton continueButton(WidgetTester tester) =>
      tester.widget<ElevatedButton>(find.byType(ElevatedButton));

  testWidgets('saves first, then stays busy until onNext completes', (
    tester,
  ) async {
    final next = Completer<void>();
    var calls = 0;
    List<String>? savedWhenCalled;
    await pumpScreen(
      tester,
      onNext: () {
        calls++;
        savedWhenCalled = [...datasource.saved];
        return next.future;
      },
    );

    await tester.tap(find.text('Theravada'));
    await tester.pump();
    await tester.tap(find.byType(ElevatedButton));
    await tester.pump();

    // The next page is decided from the saved traditions.
    expect(calls, 1);
    expect(savedWhenCalled, ['pali']);
    expect(continueButton(tester).onPressed, isNull);
    expect(
      find.descendant(
        of: find.byType(ElevatedButton),
        matching: find.byType(CircularProgressIndicator),
      ),
      findsOneWidget,
    );

    // A second tap while waiting does nothing.
    await tester.tap(find.byType(ElevatedButton), warnIfMissed: false);
    await tester.pump();
    expect(calls, 1);

    next.complete();
    await tester.pumpAndSettle();

    expect(continueButton(tester).onPressed, isNotNull);
    expect(find.text('Continue'), findsOneWidget);
  });

  testWidgets('a plain callback still moves on', (tester) async {
    var calls = 0;
    await pumpScreen(tester, onNext: () => calls++);

    await tester.tap(find.text('Vajrayana'));
    await tester.pump();
    await tester.tap(find.byType(ElevatedButton));
    await tester.pumpAndSettle();

    expect(calls, 1);
    expect(datasource.saved, ['tibetan']);
    expect(continueButton(tester).onPressed, isNotNull);
  });
}
