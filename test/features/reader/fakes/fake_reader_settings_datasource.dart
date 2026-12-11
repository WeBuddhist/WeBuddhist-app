import 'dart:async';

import 'package:flutter_pecha/features/reader/data/datasource/reader_settings_remote_datasource.dart';
import 'package:flutter_pecha/features/reader/data/models/reader_language_option.dart';
import 'package:flutter_pecha/features/reader/data/models/reader_script_option.dart';
import 'package:flutter_pecha/features/reader/data/models/reader_version_detail.dart';
import 'package:flutter_pecha/features/reader/domain/transliteration/stored_transliteration.dart';

/// Languages and versions served from memory. A language missing from
/// [versions] fails the way a network error would.
class FakeReaderSettingsDatasource implements ReaderSettingsRemoteDatasource {
  /// Stored transliterations by edition id; an edition not listed has none.
  final Map<String, List<StoredTransliteration>> transliterations = {};

  /// Lines by transliteration edition id, each by verse segment id.
  final Map<String, Map<String, String>> transliterationLines = {};

  /// How long the list of stored transliterations takes; null answers at once.
  Duration? transliterationsDelay;

  /// How long a transliteration's lines take; null answers at once.
  Duration? transliterationLinesDelay;

  /// How many more requests for lines fail, as a dropped connection would.
  int transliterationLinesFailures = 0;

  /// Every request for lines made, by transliteration edition id.
  final List<String> transliterationLinesRequests = [];

  @override
  Future<List<StoredTransliteration>> fetchTransliterations({
    required String textId,
  }) async {
    final delay = transliterationsDelay;
    if (delay != null) await Future<void>.delayed(delay);
    return transliterations[textId] ?? const [];
  }

  @override
  Future<Map<String, String>> fetchTransliterationLines({
    required String textId,
    required String transliterationId,
  }) async {
    transliterationLinesRequests.add(transliterationId);
    final delay = transliterationLinesDelay;
    if (delay != null) await Future<void>.delayed(delay);
    if (transliterationLinesFailures > 0) {
      transliterationLinesFailures--;
      throw StateError('lines of $transliterationId failed');
    }
    return transliterationLines[transliterationId] ?? const {};
  }

  FakeReaderSettingsDatasource({
    required this.languages,
    required this.versions,
    this.versionInfo = const {},
  });

  final List<ReaderLanguageOption> languages;
  final Map<String, List<ReaderVersionDetail>> versions;
  final Map<String, ReaderVersionDetail> versionInfo;

  /// Languages whose versions were asked for, in order.
  final List<String> versionRequests = [];

  /// A language listed here answers only once its completer completes.
  final Map<String, Completer<void>> gates = {};

  @override
  Future<ReaderLanguagesResponse> fetchLanguages({
    required String textId,
  }) async => ReaderLanguagesResponse(
    textId: textId,
    title: null,
    availableLanguages: languages,
  );

  @override
  Future<ReaderVersionsResponse> fetchVersions({
    required String textId,
    required String language,
  }) async {
    versionRequests.add(language);
    await gates[language]?.future;
    final found = versions[language];
    if (found == null) throw StateError('versions for $language failed');
    return ReaderVersionsResponse(
      textId: textId,
      language: language,
      availableVersions: found,
    );
  }

  @override
  Future<ReaderScriptsResponse> fetchScripts({
    required String textId,
    required String language,
  }) => throw UnimplementedError();

  @override
  Future<ReaderVersionDetail> fetchVersionInfo({
    required String versionId,
  }) async {
    final found = versionInfo[versionId];
    if (found == null) throw StateError('version $versionId missing');
    return found;
  }
}
