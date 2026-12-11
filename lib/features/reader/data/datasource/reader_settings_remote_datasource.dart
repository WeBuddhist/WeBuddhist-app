import 'package:flutter_pecha/features/reader/data/models/reader_language_option.dart';
import 'package:flutter_pecha/features/reader/data/models/reader_script_option.dart';
import 'package:flutter_pecha/features/reader/data/models/reader_version_detail.dart';
import 'package:flutter_pecha/features/reader/domain/transliteration/stored_transliteration.dart';

/// Languages, scripts and versions behind the reader's Languages sheet.
abstract class ReaderSettingsRemoteDatasource {
  Future<ReaderLanguagesResponse> fetchLanguages({required String textId});

  Future<ReaderScriptsResponse> fetchScripts({
    required String textId,
    required String language,
  });

  Future<ReaderVersionsResponse> fetchVersions({
    required String textId,
    required String language,
  });

  Future<ReaderVersionDetail> fetchVersionInfo({required String versionId});

  /// The transliterations stored for the edition [textId]; empty when it
  /// has none, and the original is then shown through the on-phone scripts.
  Future<List<StoredTransliteration>> fetchTransliterations({
    required String textId,
  });

  /// The lines of the stored transliteration [transliterationId] for each
  /// verse of the edition [textId], as HTML by the verse's segment id. A
  /// verse it has no line for has no entry.
  Future<Map<String, String>> fetchTransliterationLines({
    required String textId,
    required String transliterationId,
  });
}
