import 'dart:async';
import 'dart:math' as math;

import 'package:flutter_pecha/features/reader/domain/transliteration/stored_transliteration.dart';
import 'package:flutter_pecha/features/reader/presentation/providers/reader_settings_providers.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// How long after a failed request for a text's stored transliterations the
/// reader asks again; doubled after each failure in a row, up to
/// [readerStoredRetryMaxDelay].
const Duration readerStoredRetryDelay = Duration(seconds: 3);
const Duration readerStoredRetryMaxDelay = Duration(seconds: 48);

/// Failures in a row of one request, kept across its retries.
class _Failures {
  int count = 0;
}

final _failuresProvider = Provider.autoDispose.family<_Failures, String>(
  (ref, _) => _Failures(),
);

/// Runs [load] for the provider behind [ref], and after a failure asks again.
///
/// The reader holds these providers for as long as it is open, and a text
/// with stored transliterations is not transliterated on the phone. A
/// failed request left as it is would keep the reader on the text as
/// written until they reopened it; one dropped connection would do it.
Future<T> _retrying<T>(Ref ref, String id, Future<T> Function() load) async {
  final failures = ref.watch(_failuresProvider(id));
  try {
    final value = await load();
    failures.count = 0;
    return value;
  } catch (_) {
    final delay = readerStoredRetryDelay * (1 << math.min(failures.count, 4));
    failures.count++;
    final timer = Timer(
      delay > readerStoredRetryMaxDelay ? readerStoredRetryMaxDelay : delay,
      ref.invalidateSelf,
    );
    ref.onDispose(timer.cancel);
    rethrow;
  }
}

/// The transliterations the library stores for the edition shown as the
/// original; empty for the many texts that have none, which the reader then
/// shows through the on-phone scripts as before.
///
/// A text that has any is never transliterated on the phone: the Languages
/// sheet lists these in place of the converter's scripts.
final readerStoredTransliterationsProvider = FutureProvider.autoDispose
    .family<List<StoredTransliteration>, String>((ref, editionId) {
      final datasource = ref.watch(readerSettingsRemoteDatasourceProvider);
      return _retrying(
        ref,
        'list:$editionId',
        () => datasource.fetchTransliterations(textId: editionId),
      );
    });

/// One stored transliteration of one edition.
typedef ReaderStoredLinesKey = ({String editionId, String transliterationId});

/// The lines of a stored transliteration, as HTML by the segment id of the
/// verse each one renders. A verse without an entry has no transliteration
/// (a yig-chung instruction) and stays as written.
///
/// While a request has failed there are no lines and every verse stays as
/// written; it is asked again by itself, and at once when the reader picks
/// that transliteration again in the Languages sheet.
final readerStoredTransliterationLinesProvider = FutureProvider.autoDispose
    .family<Map<String, String>, ReaderStoredLinesKey>((ref, key) {
      final datasource = ref.watch(readerSettingsRemoteDatasourceProvider);
      return _retrying(
        ref,
        'lines:${key.editionId}>${key.transliterationId}',
        () => datasource.fetchTransliterationLines(
          textId: key.editionId,
          transliterationId: key.transliterationId,
        ),
      );
    });
