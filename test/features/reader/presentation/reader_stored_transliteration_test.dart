import 'package:flutter/material.dart';
import 'package:flutter_pecha/core/l10n/generated/app_localizations.dart';
import 'package:flutter_pecha/core/utils/local_storage_service.dart';
import 'package:flutter_pecha/features/reader/data/models/reader_settings_scope.dart';
import 'package:flutter_pecha/features/reader/data/models/reader_slot_config.dart';
import 'package:flutter_pecha/features/reader/domain/layout/reader_layout_context.dart';
import 'package:flutter_pecha/features/reader/domain/transliteration/stored_transliteration.dart';
import 'package:flutter_pecha/features/reader/presentation/providers/reader_dual_settings_provider.dart';
import 'package:flutter_pecha/features/reader/presentation/providers/reader_script_preference_provider.dart';
import 'package:flutter_pecha/features/reader/presentation/providers/reader_settings_providers.dart';
import 'package:flutter_pecha/features/reader/presentation/providers/reader_stored_transliteration_provider.dart';
import 'package:flutter_pecha/features/reader/presentation/utils/reader_transliteration.dart';
import 'package:flutter_pecha/features/reader/presentation/widgets/reader_settings/reader_languages_sheet.dart';
import 'package:flutter_pecha/features/reader/presentation/widgets/reader_settings/reader_sheet.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../fakes/fake_local_storage.dart';
import '../fakes/fake_reader_settings_datasource.dart';

/// `monlam` is a prayer the library holds the publisher's phonetics for;
/// `sutra` is a Tibetan text with none.
const _monlam = ReaderSettingsScope(
  textId: 'monlam',
  context: ReaderLayoutContext.library,
);
const _sutra = ReaderSettingsScope(
  textId: 'sutra',
  context: ReaderLayoutContext.library,
);

const _english = StoredTransliteration(
  editionId: 'monlam-en',
  script: 'Latn',
  audience: 'en',
  source: 'https://kagyumonlam.org',
);
const _french = StoredTransliteration(
  editionId: 'monlam-fr',
  script: 'Latn',
  audience: 'fr',
  source: 'https://kagyumonlam.org',
  stale: true,
);

const _tibetanLine = 'བོད་སྐྱོང';

FakeReaderSettingsDatasource _settings() =>
    FakeReaderSettingsDatasource(languages: const [], versions: const {})
      ..transliterations['monlam'] = const [_english, _french]
      ..transliterationLines['monlam-en'] = const {'v1': 'bö kyong (theirs)'}
      ..transliterationLines['monlam-fr'] = const {'v1': 'beu kyong'};

/// Draws nothing; hands the test what a verse widget would show.
class _Line extends ConsumerWidget {
  const _Line({
    required this.scope,
    required this.segmentId,
    required this.onLine,
  });

  final ReaderSettingsScope scope;
  final String segmentId;
  final ValueChanged<PrimarySegmentHtml> onLine;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    onLine(
      primarySegmentHtml(
        ref,
        content: _tibetanLine,
        language: 'bo',
        scope: scope,
        editionId: scope.textId,
        segmentId: segmentId,
      ),
    );
    return const SizedBox.shrink();
  }
}

Future<void> _settle(WidgetTester tester) async {
  for (var i = 0; i < 6; i++) {
    await tester.pump(const Duration(milliseconds: 50));
  }
}

Widget _app(
  Widget home, {
  FakeLocalStorage? storage,
  FakeReaderSettingsDatasource? settings,
}) => ProviderScope(
  overrides: [
    localStorageServiceProvider.overrideWithValue(
      storage ?? FakeLocalStorage(),
    ),
    readerSettingsRemoteDatasourceProvider.overrideWithValue(
      settings ?? _settings(),
    ),
  ],
  child: MaterialApp(
    locale: const Locale('en'),
    localizationsDelegates: AppLocalizations.localizationsDelegates,
    supportedLocales: AppLocalizations.supportedLocales,
    home: Scaffold(body: home),
  ),
);

/// The line of [segmentId] in [scope]'s text once [pick] is the script
/// picked for Tibetan.
Future<PrimarySegmentHtml> _lineFor(
  WidgetTester tester, {
  required ReaderSettingsScope scope,
  required String? pick,
  String segmentId = 'v1',
}) async {
  late PrimarySegmentHtml shown;
  await tester.pumpWidget(
    _app(
      _Line(scope: scope, segmentId: segmentId, onLine: (line) => shown = line),
    ),
  );
  final container = ProviderScope.containerOf(
    tester.element(find.byType(_Line)),
  );
  container.read(readerScriptPreferenceProvider.notifier).setScript('bo', pick);
  await _settle(tester);
  return shown;
}

ReaderSlotConfig _tibetan(String id) => ReaderSlotConfig(
  languageCode: 'bo',
  languageLabel: 'Tibetan',
  versionId: id,
  versionLabel: 'Text $id',
);

Future<ProviderContainer> _pumpSheet(
  WidgetTester tester,
  ReaderSettingsScope scope, {
  FakeReaderSettingsDatasource? settings,
}) async {
  await tester.pumpWidget(
    _app(
      ReaderLanguagesSheet(
        scope: scope,
        primaryDisplay: _tibetan(scope.textId),
        sourceSample: _tibetanLine,
      ),
      settings: settings,
    ),
  );
  await _settle(tester);
  return ProviderScope.containerOf(
    tester.element(find.byType(ReaderLanguagesSheet)),
  );
}

bool _isSelected(WidgetTester tester, String label) =>
    tester
        .widget<ReaderSheetChip>(
          find.ancestor(
            of: find.text(label),
            matching: find.byType(ReaderSheetChip),
          ),
        )
        .selected;

void main() {
  group('a verse of a text with stored transliterations', () {
    testWidgets('shows the stored line for a stored pick', (tester) async {
      final line = await _lineFor(tester, scope: _monlam, pick: _french.pickId);
      expect(line.html, 'beu kyong');
      // Latin letters take the Latin font, not the Tibetan one.
      expect(line.fontLanguage, 'en');
    });

    testWidgets('is never transliterated on the phone', (tester) async {
      // "Roman" was picked on another text; this one has the publisher's.
      final line = await _lineFor(tester, scope: _monlam, pick: 'phonetic');
      expect(line.html, 'bö kyong (theirs)');
    });

    testWidgets('stays as written where the transliteration has no line', (
      tester,
    ) async {
      final line = await _lineFor(
        tester,
        scope: _monlam,
        pick: _english.pickId,
        segmentId: 'instruction',
      );
      expect(line.html, _tibetanLine);
      expect(line.fontLanguage, 'bo');
    });

    testWidgets('is as written with no pick', (tester) async {
      final line = await _lineFor(tester, scope: _monlam, pick: null);
      expect(line.html, _tibetanLine);
    });
  });

  group('a verse of a text with none', () {
    testWidgets('is transliterated on the phone as before', (tester) async {
      final line = await _lineFor(tester, scope: _sutra, pick: 'phonetic');
      expect(line.html, 'bö kyong');
      expect(line.fontLanguage, 'en');
    });

    testWidgets('reads a stored pick as the phone\'s Roman', (tester) async {
      final line = await _lineFor(tester, scope: _sutra, pick: _english.pickId);
      expect(line.html, 'bö kyong');
    });
  });

  group('Languages sheet', () {
    testWidgets('lists the stored transliterations in place of the scripts', (
      tester,
    ) async {
      await _pumpSheet(tester, _monlam);

      expect(find.text('བོད་ཡིག'), findsOneWidget);
      expect(find.text('English'), findsOneWidget);
      expect(find.text('Français'), findsOneWidget);
      // None of the on-phone scripts.
      expect(find.text('Roman'), findsNothing);
      expect(find.text('देवनागरी'), findsNothing);
      expect(_isSelected(tester, 'བོད་ཡིག'), isTrue);
    });

    testWidgets('picking one again asks at once for lines that failed', (
      tester,
    ) async {
      final settings = _settings()..transliterationLinesFailures = 1;
      final container = await _pumpSheet(tester, _monlam, settings: settings);
      final lines = readerStoredTransliterationLinesProvider((
        editionId: 'monlam',
        transliterationId: 'monlam-en',
      ));
      // Held as the open reader holds the shown one's lines.
      final held = container.listen(lines, (_, __) {});
      addTearDown(held.close);

      await _settle(tester);
      expect(container.read(lines).hasError, isTrue);
      expect(settings.transliterationLinesRequests, ['monlam-en']);

      // Well before the reader would ask again by itself.
      await tester.tap(find.text('English'));
      await _settle(tester);
      expect(settings.transliterationLinesRequests, ['monlam-en', 'monlam-en']);
      expect(container.read(lines).valueOrNull, {'v1': 'bö kyong (theirs)'});
    });

    testWidgets('a text with none keeps the on-phone scripts', (tester) async {
      await _pumpSheet(tester, _sutra);

      expect(find.text('Roman'), findsOneWidget);
      expect(find.text('देवनागरी'), findsOneWidget);
      expect(find.text('Français'), findsNothing);
    });

    testWidgets('picking one shows it, and says when it is out of date', (
      tester,
    ) async {
      final container = await _pumpSheet(tester, _monlam);
      final l10n =
          AppLocalizations.of(
            tester.element(find.byType(ReaderLanguagesSheet)),
          )!;
      expect(find.text(l10n.reader_transliteration_stale), findsNothing);

      await tester.tap(find.text('Français'));
      await _settle(tester);

      expect(_isSelected(tester, 'Français'), isTrue);
      expect(_isSelected(tester, 'བོད་ཡིག'), isFalse);
      expect(
        container.read(readerScriptPreferenceProvider)['bo'],
        _french.pickId,
      );
      // The French one was made before the Tibetan was last edited.
      expect(find.text(l10n.reader_transliteration_stale), findsOneWidget);

      await tester.tap(find.text('English'));
      await _settle(tester);
      expect(_isSelected(tester, 'English'), isTrue);
      expect(find.text(l10n.reader_transliteration_stale), findsNothing);

      await tester.tap(find.text('བོད་ཡིག'));
      await _settle(tester);
      expect(container.read(readerScriptPreferenceProvider)['bo'], isNull);
    });

    testWidgets(
      'a script picked elsewhere selects the reader\'s own language',
      (tester) async {
        final container = await _pumpSheet(tester, _monlam);
        container
            .read(readerScriptPreferenceProvider.notifier)
            .setScript('bo', 'phonetic');
        await _settle(tester);

        expect(_isSelected(tester, 'English'), isTrue);
        // The on-phone script itself is not in force for this text.
        expect(
          container.read(
            readerOriginalScriptProvider(
              ReaderScriptScope(
                scope: _monlam,
                language: 'bo',
                editionId: 'monlam',
              ),
            ),
          ),
          isNull,
        );
      },
    );
  });
}
