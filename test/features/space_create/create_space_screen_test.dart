import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_pecha/core/config/locale/locale_notifier.dart';
import 'package:flutter_pecha/core/l10n/generated/app_localizations.dart';
import 'package:flutter_pecha/features/auth/presentation/providers/auth_notifier.dart';
import 'package:flutter_pecha/features/auth/presentation/providers/state_providers.dart';
import 'package:flutter_pecha/features/auth/presentation/state/auth_state.dart';
import 'package:flutter_pecha/features/onboarding/data/models/tradition_models.dart';
import 'package:flutter_pecha/features/space_create/data/space_create_remote_datasource.dart';
import 'package:flutter_pecha/features/space_create/domain/space_create_draft.dart';
import 'package:flutter_pecha/features/space_create/presentation/providers/space_create_providers.dart';
import 'package:flutter_pecha/features/space_create/presentation/screens/create_space_screen.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

class _FixedContentLanguage extends StateNotifier<String>
    implements ContentLanguageNotifier {
  _FixedContentLanguage() : super('en');

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

/// Signed out, so the joined-spaces refresh after publishing is a no-op.
class _SignedOutAuth extends StateNotifier<AuthState> implements AuthNotifier {
  _SignedOutAuth() : super(const AuthState(isLoggedIn: false));

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeDatasource extends SpaceCreateRemoteDatasource {
  _FakeDatasource() : super(dio: Dio());

  final uploads = <String>[];
  CreateSpaceRequest? created;
  final published = <String>[];
  Object? publishError;

  @override
  Future<List<Tradition>> fetchTraditions() async => const [
    Tradition(code: 'tibetan', name: 'Vajrayana'),
    Tradition(code: 'pali', name: 'Theravada'),
  ];

  @override
  Future<String> uploadImageFile(File file) async {
    uploads.add(file.path);
    return 'key-${uploads.length}';
  }

  @override
  Future<String> uploadImageBytes(List<int> bytes, String filename) async {
    uploads.add(filename);
    return 'key-${uploads.length}';
  }

  @override
  Future<String> createSpace(CreateSpaceRequest request) async {
    created = request;
    return 'space-1';
  }

  @override
  Future<void> publishSpace(String spaceId) async {
    final error = publishError;
    if (error != null) {
      publishError = null;
      throw error;
    }
    published.add(spaceId);
  }
}

Future<void> _pumpHost(
  WidgetTester tester,
  _FakeDatasource datasource,
  ValueChanged<String?> onResult,
) async {
  tester.view.physicalSize = const Size(1170, 2532);
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.reset);

  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        contentLanguageProvider.overrideWith((ref) => _FixedContentLanguage()),
        authProvider.overrideWith((ref) => _SignedOutAuth()),
        spaceCreateRemoteDatasourceProvider.overrideWithValue(datasource),
      ],
      child: MaterialApp(
        locale: const Locale('en'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Builder(
          builder:
              (context) => Scaffold(
                body: TextButton(
                  onPressed:
                      () async =>
                          onResult(await CreateSpaceScreen.open(context)),
                  child: const Text('open'),
                ),
              ),
        ),
      ),
    ),
  );
  await tester.tap(find.text('open'));
  await tester.pumpAndSettle();
}

Finder get _createButton => find.text('Create practice space').last;

Future<void> _tapCreate(WidgetTester tester) async {
  await tester.ensureVisible(_createButton);
  await tester.tap(_createButton);
  await tester.pumpAndSettle();
}

Future<void> _acceptTerms(WidgetTester tester) async {
  final terms = find.textContaining('I have read and agree');
  await tester.ensureVisible(terms);
  // Left of the link, on the sentence.
  await tester.tapAt(tester.getTopLeft(terms) + const Offset(10, 8));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('shows the Figma form with presets and Private by default', (
    tester,
  ) async {
    await _pumpHost(tester, _FakeDatasource(), (_) {});

    expect(find.text('Logo'), findsOneWidget);
    expect(find.text('Change logo'), findsOneWidget);
    expect(find.text('Change banner'), findsOneWidget);
    expect(find.text('Title & About'), findsOneWidget);
    expect(find.text('English title'), findsOneWidget);
    expect(find.text('Private'), findsOneWidget);
    expect(find.text('All'), findsOneWidget);
  });

  testWidgets('needs the terms, then a title, before creating', (tester) async {
    final datasource = _FakeDatasource();
    await _pumpHost(tester, datasource, (_) {});

    // Disabled until the terms are accepted.
    await _tapCreate(tester);
    expect(find.text('Enter a title'), findsNothing);

    await _acceptTerms(tester);
    await _tapCreate(tester);

    expect(find.text('Enter a title'), findsOneWidget);
    expect(datasource.created, isNull);
    expect(datasource.uploads, isEmpty);
  });

  testWidgets('uploads the presets, creates, publishes and pops the id', (
    tester,
  ) async {
    final datasource = _FakeDatasource();
    String? result;
    await _pumpHost(tester, datasource, (id) => result = id);

    await tester.enterText(find.byType(TextField).first, '  Morning Sit  ');
    await tester.ensureVisible(find.text('All'));
    await tester.tap(find.text('All'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Theravada'));
    await tester.pumpAndSettle();
    await _acceptTerms(tester);
    await _tapCreate(tester);

    expect(datasource.uploads, ['logo_lotus.png', 'banner_sunset.png']);
    final request = datasource.created!;
    expect(request.isPublic, isFalse);
    expect(request.traditionCode, 'pali');
    expect(request.avatarKey, 'key-1');
    expect(request.bannerKey, 'key-2');
    expect(request.metadata.single.title, 'Morning Sit');
    expect(request.metadata.single.language, 'en');
    expect(datasource.published, ['space-1']);
    expect(result, 'space-1');
  });

  testWidgets('a failed publish retries without creating a second space', (
    tester,
  ) async {
    final datasource = _FakeDatasource()..publishError = Exception('down');
    String? result;
    await _pumpHost(tester, datasource, (id) => result = id);

    await tester.enterText(find.byType(TextField).first, 'Morning Sit');
    await _acceptTerms(tester);
    await _tapCreate(tester);

    expect(
      find.text("Your space was saved but couldn't go live. Please try again."),
      findsOneWidget,
    );
    expect(result, isNull);

    datasource.created = null;
    tester
        .state<ScaffoldMessengerState>(find.byType(ScaffoldMessenger))
        .removeCurrentSnackBar();
    await tester.pumpAndSettle();
    await _tapCreate(tester);

    expect(datasource.created, isNull, reason: 'no second create');
    expect(datasource.uploads, hasLength(2));
    expect(datasource.published, ['space-1']);
    expect(result, 'space-1');
  });
}
