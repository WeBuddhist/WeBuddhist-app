import 'package:flutter_pecha/features/reader/domain/transliteration/stored_transliteration.dart';
import 'package:flutter_pecha/features/reader/presentation/providers/reader_settings_providers.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// The transliterations the library stores for the edition shown as the
/// original; empty for the many texts that have none, which the reader then
/// shows through the on-phone scripts as before.
///
/// A text that has any is never transliterated on the phone: the Languages
/// sheet lists these in place of the converter's scripts.
final readerStoredTransliterationsProvider = FutureProvider.autoDispose
    .family<List<StoredTransliteration>, String>((ref, editionId) {
      final datasource = ref.watch(readerSettingsRemoteDatasourceProvider);
      return datasource.fetchTransliterations(textId: editionId);
    });

/// One stored transliteration of one edition.
typedef ReaderStoredLinesKey = ({String editionId, String transliterationId});

/// The lines of a stored transliteration, as HTML by the segment id of the
/// verse each one renders. A verse without an entry has no transliteration
/// (a yig-chung instruction) and stays as written.
final readerStoredTransliterationLinesProvider = FutureProvider.autoDispose
    .family<Map<String, String>, ReaderStoredLinesKey>((ref, key) {
      final datasource = ref.watch(readerSettingsRemoteDatasourceProvider);
      return datasource.fetchTransliterationLines(
        textId: key.editionId,
        transliterationId: key.transliterationId,
      );
    });
