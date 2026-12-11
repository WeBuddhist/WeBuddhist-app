import 'package:flutter_pecha/features/reader/presentation/providers/reader_settings_providers.dart';
import 'package:flutter_pecha/features/reader/presentation/providers/reader_stored_transliteration_provider.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../fakes/fake_reader_settings_datasource.dart';

void main() {
  const key = (editionId: 'T', transliterationId: 'T-en');
  final lines = readerStoredTransliterationLinesProvider(key);

  /// The lines provider held as the open reader holds it, over a library
  /// that fails the next [failures] requests.
  (ProviderContainer, FakeReaderSettingsDatasource) held(int failures) {
    final settings =
        FakeReaderSettingsDatasource(languages: const [], versions: const {})
          ..transliterationLines['T-en'] = const {'v1': 'bö kyong'}
          ..transliterationLinesFailures = failures;
    final container = ProviderContainer(
      overrides: [
        readerSettingsRemoteDatasourceProvider.overrideWithValue(settings),
      ],
    );
    addTearDown(container.dispose);
    final sub = container.listen(lines, (_, __) {});
    addTearDown(sub.close);
    return (container, settings);
  }

  testWidgets('lines that failed to load are asked for again', (tester) async {
    final (container, settings) = held(1);
    await tester.pump();
    expect(container.read(lines).hasError, isTrue);
    expect(container.read(lines).valueOrNull, isNull);

    await tester.pump(readerStoredRetryDelay);
    await tester.pump();
    expect(container.read(lines).valueOrNull, {'v1': 'bö kyong'});
    expect(settings.transliterationLinesRequests, hasLength(2));
  });

  testWidgets('each failure in a row waits twice as long', (tester) async {
    final (container, settings) = held(2);
    await tester.pump();
    await tester.pump(readerStoredRetryDelay);
    await tester.pump();
    expect(settings.transliterationLinesRequests, hasLength(2));
    expect(container.read(lines).valueOrNull, isNull);

    // Not yet after the first delay again.
    await tester.pump(readerStoredRetryDelay);
    await tester.pump();
    expect(settings.transliterationLinesRequests, hasLength(2));

    await tester.pump(readerStoredRetryDelay);
    await tester.pump();
    expect(settings.transliterationLinesRequests, hasLength(3));
    expect(container.read(lines).valueOrNull, {'v1': 'bö kyong'});
  });

  testWidgets('a reader that closed asks no more', (tester) async {
    final settings = FakeReaderSettingsDatasource(
      languages: const [],
      versions: const {},
    )..transliterationLinesFailures = 5;
    final container = ProviderContainer(
      overrides: [
        readerSettingsRemoteDatasourceProvider.overrideWithValue(settings),
      ],
    );
    final sub = container.listen(lines, (_, __) {});
    await tester.pump();
    sub.close();
    container.dispose();

    await tester.pump(readerStoredRetryMaxDelay);
    expect(settings.transliterationLinesRequests, hasLength(1));
  });
}
