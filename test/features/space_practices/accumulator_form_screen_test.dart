import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_pecha/core/config/locale/locale_notifier.dart';
import 'package:flutter_pecha/core/l10n/generated/app_localizations.dart';
import 'package:flutter_pecha/core/localization/app_language.dart';
import 'package:flutter_pecha/core/localization/cupertino_localizations_bo.dart';
import 'package:flutter_pecha/core/localization/material_localizations_bo.dart';
import 'package:flutter_pecha/core/localization/languages_providers.dart';
import 'package:flutter_pecha/features/mala/presentation/providers/mala_appearance_provider.dart';
import 'package:flutter_pecha/features/space_create/data/space_create_remote_datasource.dart';
import 'package:flutter_pecha/features/space_create/presentation/providers/space_create_providers.dart';
import 'package:flutter_pecha/features/space_practices/data/space_practices_remote_datasource.dart';
import 'package:flutter_pecha/features/space_practices/domain/space_accumulator_models.dart';
import 'package:flutter_pecha/features/space_practices/presentation/providers/space_practices_providers.dart';
import 'package:flutter_pecha/features/space_practices/presentation/screens/accumulator_form_screen.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

class _FixedContentLanguage extends StateNotifier<String>
    implements ContentLanguageNotifier {
  _FixedContentLanguage() : super('en');

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakePractices extends SpacePracticesRemoteDatasource {
  _FakePractices() : super(dio: Dio());

  SpaceAccumulatorRequest? created;
  String? updatedId;
  SpaceAccumulatorRequest? updated;

  @override
  Future<String> createAccumulator(
    String spaceId,
    SpaceAccumulatorRequest request,
  ) async {
    created = request;
    return 'a-new';
  }

  @override
  Future<SpaceAccumulatorDetail> fetchAccumulatorForEdit(String id) async {
    return SpaceAccumulatorDetail(
      id: id,
      texts: const [
        SpaceAccumulatorText(
          language: 'en',
          title: 'Tara 100k',
          description: 'Together.',
        ),
      ],
      imageKey: 'images/cover.webp',
      targetCount: 100000,
      startDate: DateTime(2026, 12, 8),
      mantraId: 'm1',
      links: const [SpaceAccumulatorLink(url: 'https://youtu.be/x')],
    );
  }

  @override
  Future<void> updateAccumulator(
    String id,
    SpaceAccumulatorRequest request,
  ) async {
    updatedId = id;
    updated = request;
  }

  @override
  Future<List<SpaceMantraOption>> fetchSpaceMantras(
    String spaceId, {
    String? language,
  }) async => const [
    SpaceMantraOption(
      id: 'm1',
      titles: {'en': 'Green Tara'},
      isSpaceOwned: false,
    ),
  ];
}

class _FakeUploads extends SpaceCreateRemoteDatasource {
  _FakeUploads() : super(dio: Dio());

  final uploaded = <String>[];

  @override
  Future<String> uploadImageBytes(List<int> bytes, String filename) async {
    uploaded.add(filename);
    return 'key-${uploaded.length}';
  }
}

Future<void> _pump(
  WidgetTester tester,
  _FakePractices practices, {
  _FakeUploads? uploads,
  String? accumulatorId,
  ValueChanged<bool?>? onResult,
  Locale locale = const Locale('en'),
}) async {
  tester.view.physicalSize = const Size(1170, 2532);
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.reset);

  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        contentLanguageProvider.overrideWith((ref) => _FixedContentLanguage()),
        resolvedContentLanguagesProvider.overrideWithValue(
          AppLanguage.bundledFallback,
        ),
        spacePracticesRemoteDatasourceProvider.overrideWithValue(practices),
        spaceCreateRemoteDatasourceProvider.overrideWithValue(
          uploads ?? _FakeUploads(),
        ),
        spaceAccumulatorPresetsProvider.overrideWith((ref) async => const []),
        malaSkinsProvider.overrideWith((ref) async => const []),
      ],
      child: MaterialApp(
        locale: locale,
        localizationsDelegates: const [
          MaterialLocalizationsBo.delegate,
          CupertinoLocalizationsBo.delegate,
          ...AppLocalizations.localizationsDelegates,
        ],
        supportedLocales: AppLocalizations.supportedLocales,
        home: Builder(
          builder:
              (context) => Scaffold(
                body: TextButton(
                  onPressed: () async {
                    final result = await AccumulatorFormScreen.open(
                      context,
                      spaceId: 's1',
                      accumulatorId: accumulatorId,
                    );
                    onResult?.call(result);
                  },
                  child: const Text('open'),
                ),
              ),
        ),
      ),
    ),
  );
  // Some locales' delegates load asynchronously.
  await tester.pumpAndSettle();
  await tester.tap(find.text('open'));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('shows Studio\'s fields in order with Cancel and Create', (
    tester,
  ) async {
    await _pump(tester, _FakePractices());

    for (final label in [
      'Create accumulator',
      'Change image',
      'Title & About',
      'Target count',
      'Start date',
      'End date',
      'Linked preset',
      'None (optional)',
      'Mantra',
      'Search mantras',
      'Mala bead',
      'Videos and other links',
      'Cancel',
    ]) {
      expect(find.text(label), findsWidgets, reason: label);
    }
    // Required, with its red asterisk.
    expect(find.text('Cover image *', findRichText: true), findsOneWidget);
    expect(find.text('Create'), findsOneWidget);
  });

  testWidgets('Create with nothing filled in shows what is missing', (
    tester,
  ) async {
    final practices = _FakePractices();
    await _pump(tester, practices);

    await tester.tap(find.text('Create'));
    await tester.pumpAndSettle();

    // The preset cover is already chosen, so only the text is missing.
    expect(find.text('Add a cover image'), findsNothing);
    expect(find.text('Enter a title'), findsOneWidget);
    expect(find.text('Enter a description'), findsOneWidget);
    expect(practices.created, isNull);
  });

  testWidgets('Create uploads the preset cover and creates the accumulator', (
    tester,
  ) async {
    final practices = _FakePractices();
    final uploads = _FakeUploads();
    await _pump(tester, practices, uploads: uploads);

    await tester.enterText(find.byType(TextField).at(0), 'Tara 100k');
    await tester.enterText(find.byType(TextField).at(1), 'Together.');
    await tester.tap(find.text('Create'));
    await tester.pumpAndSettle();

    expect(uploads.uploaded, ['banner_sunset.png']);
    final request = practices.created!;
    expect(request.imageKey, 'key-1');
    expect(request.texts.single.title, 'Tara 100k');
  });

  testWidgets('a target below 1 and an invalid link are flagged', (
    tester,
  ) async {
    await _pump(tester, _FakePractices());

    await tester.enterText(find.widgetWithText(TextField, 'e.g. 10000'), '0');
    await tester.pumpAndSettle();
    expect(find.text('Enter a whole number of 1 or more'), findsOneWidget);

    final addLink = find.text('+ Add link');
    await tester.ensureVisible(addLink);
    await tester.tap(addLink);
    await tester.pumpAndSettle();
    await tester.enterText(find.widgetWithText(TextField, 'https://…'), 'nope');
    await tester.tap(find.text('Create'));
    await tester.pumpAndSettle();
    expect(
      find.text('Enter a web address starting with https://'),
      findsOneWidget,
    );
  });

  testWidgets('edit fills the form and saves without uploading the cover', (
    tester,
  ) async {
    final practices = _FakePractices();
    bool? result;
    await _pump(
      tester,
      practices,
      accumulatorId: 'a1',
      onResult: (value) => result = value,
    );

    expect(find.text('Edit accumulator'), findsOneWidget);
    expect(find.text('Tara 100k'), findsOneWidget);
    expect(find.text('100000'), findsOneWidget);
    expect(find.text('Green Tara'), findsOneWidget);
    expect(find.text('https://youtu.be/x'), findsOneWidget);

    await tester.enterText(
      find.widgetWithText(TextField, 'Tara 100k'),
      'Tara 200k',
    );
    await tester.enterText(find.widgetWithText(TextField, '100000'), '200000');
    await tester.tap(find.text('Save changes'));
    await tester.pumpAndSettle();

    expect(practices.updatedId, 'a1');
    final request = practices.updated!;
    expect(request.imageKey, isNull);
    expect(request.texts.single.title, 'Tara 200k');
    expect(request.targetCount, 200000);
    expect(request.mantraId, 'm1');
    // Unchanged dates stay out, so the stored times are kept.
    expect(request.startDate, isNull);
    expect(request.endDate, isNull);
    expect(request.links.single.url, 'https://youtu.be/x');
    expect(result, isTrue);
  });

  testWidgets('edit sends a date only once it is changed', (tester) async {
    final practices = _FakePractices();
    await _pump(tester, practices, accumulatorId: 'a1');

    await tester.tap(find.text('Dec 8, 2026'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('15'));
    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Save changes'));
    await tester.pumpAndSettle();

    expect(practices.updated!.startDate, DateTime(2026, 12, 15));
  });

  testWidgets('in Tibetan a saved date still shows, in a format intl has', (
    tester,
  ) async {
    // intl has no Tibetan date data; formatting with `bo` would throw.
    await _pump(
      tester,
      _FakePractices(),
      accumulatorId: 'a1',
      locale: const Locale('bo'),
    );

    expect(tester.takeException(), isNull);
    expect(find.text('Dec 8, 2026'), findsOneWidget);
  });
}
