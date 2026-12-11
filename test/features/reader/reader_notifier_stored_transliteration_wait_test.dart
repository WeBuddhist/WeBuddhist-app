import 'package:flutter_pecha/core/utils/local_storage_service.dart';
import 'package:flutter_pecha/features/reader/data/models/navigation_context.dart';
import 'package:flutter_pecha/features/reader/data/models/reader_state.dart';
import 'package:flutter_pecha/features/reader/domain/layout/reader_layout_context.dart';
import 'package:flutter_pecha/features/reader/domain/transliteration/stored_transliteration.dart';
import 'package:flutter_pecha/features/reader/presentation/providers/reader_context_layout_provider.dart';
import 'package:flutter_pecha/features/reader/presentation/providers/reader_notifier.dart';
import 'package:flutter_pecha/features/reader/presentation/providers/reader_script_preference_provider.dart';
import 'package:flutter_pecha/features/reader/presentation/providers/reader_settings_providers.dart';
import 'package:flutter_pecha/features/reader/presentation/providers/reader_stored_transliteration_provider.dart';
import 'package:flutter_pecha/features/texts/data/models/section.dart';
import 'package:flutter_pecha/features/texts/data/models/segment.dart';
import 'package:flutter_pecha/features/texts/data/models/text/reader_response.dart';
import 'package:flutter_pecha/features/texts/data/models/text/toc.dart';
import 'package:flutter_pecha/features/texts/data/models/text_detail.dart';
import 'package:flutter_pecha/features/texts/presentation/providers/texts_provider.dart';
import 'package:flutter_pecha/core/error/failures.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';

import 'fakes/fake_local_storage.dart';
import 'fakes/fake_reader_settings_datasource.dart';

const _english = StoredTransliteration(
  editionId: 'T-en',
  script: 'Latn',
  audience: 'en',
  source: 'https://kagyumonlam.org',
  stale: false,
);

const _params = ReaderParams(textId: 'T');

/// A one-verse Tibetan prayer.
final _page = ReaderResponse(
  textDetail: TextDetail(
    id: 'T',
    title: 'Prayer',
    language: 'bo',
    type: 'text',
    groupId: '',
    isPublished: true,
    createdDate: '',
    updatedDate: '',
    publishedDate: '',
    publishedBy: '',
  ),
  content: Toc(
    id: 'T',
    textId: 'T',
    sections: [
      Section(
        id: 'T',
        sectionNumber: 1,
        segments: [Segment(segmentId: 'v1', segmentNumber: 1, content: 'v1')],
        sections: const [],
      ),
    ],
  ),
  size: 20,
  paginationDirection: 'next',
  currentSegmentPosition: 1,
  lastSegmentPosition: 1,
  totalSegments: 1,
);

void main() {
  /// Opens the prayer for a reader who reads its English transliteration,
  /// with the list and the lines each taking as long as given.
  Future<ProviderContainer> open(
    WidgetTester tester, {
    required Duration list,
    required Duration lines,
  }) async {
    final settings =
        FakeReaderSettingsDatasource(languages: const [], versions: const {})
          ..transliterations['T'] = const [_english]
          ..transliterationLines['T-en'] = const {'v1': 'bö kyong'}
          ..transliterationsDelay = list
          ..transliterationLinesDelay = lines;
    final container = ProviderContainer(
      overrides: [
        localStorageServiceProvider.overrideWithValue(FakeLocalStorage()),
        readerSettingsRemoteDatasourceProvider.overrideWithValue(settings),
        textDetailsFutureProvider.overrideWith(
          (ref, params) async => Right<Failure, ReaderResponse>(_page),
        ),
      ],
    );
    addTearDown(container.dispose);
    final preference = container.read(readerScriptPreferenceProvider.notifier);
    await preference.loaded;
    preference.setScript('bo', _english.pickId);
    final sub = container.listen(readerNotifierProvider(_params), (_, __) {});
    addTearDown(sub.close);
    return container;
  }

  ReaderStatus statusOf(ProviderContainer container) =>
      container.read(readerNotifierProvider(_params)).status;

  testWidgets('the page waits for the list and the lines when they are quick', (
    tester,
  ) async {
    final container = await open(
      tester,
      list: const Duration(seconds: 1),
      lines: const Duration(seconds: 1),
    );
    await tester.pump(const Duration(milliseconds: 1900));
    expect(statusOf(container), isNot(ReaderStatus.loaded));
    await tester.pump(const Duration(milliseconds: 200));
    expect(statusOf(container), ReaderStatus.loaded);
    expect(
      container
          .read(
            readerStoredTransliterationLinesProvider((
              editionId: 'T',
              transliterationId: 'T-en',
            )),
          )
          .valueOrNull,
      {'v1': 'bö kyong'},
    );
  });

  testWidgets('a slow list and slow lines share the one wait', (tester) async {
    final container = await open(
      tester,
      list: const Duration(seconds: 3),
      lines: const Duration(seconds: 3),
    );
    await tester.pump(const Duration(milliseconds: 3900));
    expect(statusOf(container), isNot(ReaderStatus.loaded));
    // Four seconds in all, not four for each.
    await tester.pump(const Duration(milliseconds: 200));
    expect(statusOf(container), ReaderStatus.loaded);

    // The lines still come, for the page to change to.
    await tester.pump(const Duration(seconds: 2));
    expect(
      container
          .read(
            readerStoredTransliterationLinesProvider((
              editionId: 'T',
              transliterationId: 'T-en',
            )),
          )
          .valueOrNull,
      {'v1': 'bö kyong'},
    );
  });
  group('a first visit from an event, with no script saved', () {
    const eventParams = ReaderParams(
      textId: 'T',
      navigationContext: NavigationContext(
        source: NavigationSource.plan,
        eventId: 'event-1',
      ),
    );
    final lines = readerStoredTransliterationLinesProvider((
      editionId: 'T',
      transliterationId: 'T-en',
    ));

    Future<ProviderContainer> openFromEvent(WidgetTester tester) async {
      final settings =
          FakeReaderSettingsDatasource(languages: const [], versions: const {})
            ..transliterations['T'] = const [_english]
            ..transliterationLines['T-en'] = const {'v1': 'bö kyong'}
            ..transliterationsDelay = const Duration(seconds: 1)
            ..transliterationLinesDelay = const Duration(seconds: 1);
      final container = ProviderContainer(
        overrides: [
          localStorageServiceProvider.overrideWithValue(FakeLocalStorage()),
          readerSettingsRemoteDatasourceProvider.overrideWithValue(settings),
          textDetailsFutureProvider.overrideWith(
            (ref, params) async => Right<Failure, ReaderResponse>(_page),
          ),
        ],
      );
      addTearDown(container.dispose);
      return container;
    }

    testWidgets('the page opens with the default one already in', (
      tester,
    ) async {
      final container = await openFromEvent(tester);
      final sub = container.listen(
        readerNotifierProvider(eventParams),
        (_, __) {},
      );
      addTearDown(sub.close);

      await tester.pump(const Duration(milliseconds: 1900));
      expect(
        container.read(readerNotifierProvider(eventParams)).status,
        isNot(ReaderStatus.loaded),
      );
      await tester.pump(const Duration(milliseconds: 200));
      expect(
        container.read(readerNotifierProvider(eventParams)).status,
        ReaderStatus.loaded,
      );
      expect(container.read(lines).valueOrNull, {'v1': 'bö kyong'});
    });

    testWidgets('a saved "as written" asks for no lines', (tester) async {
      final container = await openFromEvent(tester);
      final store = container.read(
        readerContextLayoutProvider(ReaderLayoutContext.event).notifier,
      );
      await store.loaded;
      store.setScript('bo', null);
      final sub = container.listen(
        readerNotifierProvider(eventParams),
        (_, __) {},
      );
      addTearDown(sub.close);

      // Only the list is waited for.
      await tester.pump(const Duration(milliseconds: 1100));
      expect(
        container.read(readerNotifierProvider(eventParams)).status,
        ReaderStatus.loaded,
      );
      expect(container.exists(lines), isFalse);
    });
  });
}
