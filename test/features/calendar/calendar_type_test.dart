import 'dart:async';
import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_pecha/core/cache/screen_cache/screen_cache_providers.dart';
import 'package:flutter_pecha/core/di/core_providers.dart';
import 'package:flutter_pecha/core/l10n/generated/app_localizations.dart';
import 'package:flutter_pecha/core/storage/storage_keys.dart';
import 'package:flutter_pecha/core/storage/storage_service.dart';
import 'package:flutter_pecha/features/calendar/data/datasource/calendar_preferences_remote.dart';
import 'package:flutter_pecha/features/calendar/data/datasource/calendar_remote_datasource.dart';
import 'package:flutter_pecha/features/calendar/domain/models/calendar_space.dart';
import 'package:flutter_pecha/features/calendar/domain/models/calendar_type.dart';
import 'package:flutter_pecha/features/calendar/presentation/providers/calendar_event_sources_providers.dart';
import 'package:flutter_pecha/features/calendar/presentation/providers/calendar_type_providers.dart';
import 'package:flutter_pecha/features/calendar/presentation/providers/tibetan_calendar_providers.dart';
import 'package:flutter_pecha/features/calendar/presentation/widgets/choose_calendar_sheet.dart';
import 'package:flutter_pecha/features/onboarding/presentation/providers/user_tradition_codes_provider.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/fake_screen_cache_store.dart';

/// Records each request and answers with [reply].
class _Recorder extends Interceptor {
  _Recorder(this.reply);

  final Object? reply;
  final requests = <RequestOptions>[];

  @override
  void onRequest(RequestOptions options, RequestInterceptorHandler handler) {
    requests.add(options);
    handler.resolve(
      Response(requestOptions: options, statusCode: 200, data: reply),
    );
  }
}

/// Tradition codes fixed for a test; null stays loading.
class _FixedTraditionCodes extends UserTraditionCodesNotifier {
  _FixedTraditionCodes(this._codes);

  final List<String>? _codes;

  @override
  FutureOr<List<String>> build() => _codes ?? Completer<List<String>>().future;

  /// The viewer changed their traditions.
  void setCodes(List<String> codes) => state = AsyncData(codes);
}

class _MemoryStorage implements StorageService {
  _MemoryStorage([Map<String, Object?>? values]) : values = {...?values};

  final Map<String, Object?> values;

  @override
  Future<T?> get<T>(String key) async => values[key] as T?;

  @override
  Future<bool> set<T>(String key, T value) async {
    values[key] = value;
    return true;
  }

  @override
  Future<bool> delete(String key) async => values.remove(key) != null;

  @override
  Future<bool> clear() async {
    values.clear();
    return true;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

/// Storage whose reads wait for [open], like a cold start on a fresh phone.
class _SlowStorage extends _MemoryStorage {
  _SlowStorage([super.values]);

  final _gate = Completer<void>();

  void open() => _gate.complete();

  @override
  Future<T?> get<T>(String key) async {
    final value = values[key] as T?;
    await _gate.future;
    return value;
  }
}

/// The account's settings; [fail] makes every write fail.
class _FakeAccount implements CalendarPreferencesRemote {
  bool fail = false;
  final writes = <String, Object?>{};

  @override
  Future<Map<String, dynamic>> read() async => {};

  @override
  Future<void> write(String key, Object? value) async {
    if (fail) throw Exception('offline');
    writes[key] = value;
  }
}

/// An account whose writes each wait for the test to accept or reject them.
class _HeldAccount implements CalendarPreferencesRemote {
  final writes = <(Object?, Completer<void>)>[];

  @override
  Future<Map<String, dynamic>> read() async => {};

  @override
  Future<void> write(String key, Object? value) {
    final reply = Completer<void>();
    writes.add((value, reply));
    return reply.future;
  }
}

/// An account whose read waits for the test to [answer] it.
class _SlowReadAccount implements CalendarPreferencesRemote {
  final _reply = Completer<Map<String, dynamic>>();
  int reads = 0;
  final writes = <String, Object?>{};

  void answer(Map<String, dynamic> preferences) => _reply.complete(preferences);

  @override
  Future<Map<String, dynamic>> read() {
    reads++;
    return _reply.future;
  }

  @override
  Future<void> write(String key, Object? value) async => writes[key] = value;
}

/// `GET /calendar/types` as production serves it.
const _apiTypes = [
  {
    'tradition': 'vajrayana',
    'types': ['phugpa', 'tsurphu', 'nyingmapa'],
  },
  {
    'tradition': 'theravada',
    'types': ['mahanikaya', 'myanmar', 'sinhalese'],
  },
  {
    'tradition': 'mahayana',
    'types': ['chinese', 'korean'],
  },
];

Map<String, List<String>> _asMap(List<CalendarTradition> traditions) => {
  for (final t in traditions) t.code: t.types,
};

Future<void> _settle() => Future<void>.delayed(Duration.zero);

void main() {
  group('calendar types', () {
    test('parse by tradition, skipping malformed rows', () {
      final parsed = CalendarTradition.listFromJson([
        ..._apiTypes,
        {'tradition': '', 'types': <String>[]},
        {
          'types': <String>['x'],
        },
        'junk',
      ]);
      expect(parsed.map((t) => t.code), ['vajrayana', 'theravada', 'mahayana']);
      expect(parsed.first.types, ['phugpa', 'tsurphu', 'nyingmapa']);
    });

    test('the datasource reads GET /calendar/types', () async {
      final recorder = _Recorder(_apiTypes);
      final remote = CalendarRemoteDatasource(
        dio: Dio()..interceptors.add(recorder),
      );
      final types = await remote.fetchTypes();
      expect(recorder.requests.single.path, '/calendar/types');
      expect(types, hasLength(3));
    });

    test('month and today ask for the chosen calendar', () async {
      final recorder = _Recorder({'year': 2026, 'month': 11, 'days': []});
      final remote = CalendarRemoteDatasource(
        dio: Dio()..interceptors.add(recorder),
      );
      await remote.fetchMonthJson(2026, 11, calendarType: 'tsurphu');
      await remote.fetchMonthJson(2026, 12);
      expect(recorder.requests[0].path, '/calendar/2026/11');
      expect(recorder.requests[0].queryParameters, {
        'calendar_type': 'tsurphu',
      });
      expect(recorder.requests[1].queryParameters, {'calendar_type': 'phugpa'});
    });
  });

  group('calendar choices', () {
    final all = CalendarTradition.listFromJson(_apiTypes);

    test('only calendars the backend computes are offered', () {
      expect(_asMap(calendarChoices(all, added: const {'phugpa'})), {
        'vajrayana': ['phugpa', 'tsurphu', 'nyingmapa'],
        'theravada': ['mahanikaya', 'myanmar'],
        'mahayana': ['chinese'],
      });
    });

    test('a guest or a viewer without traditions sees every one', () {
      final guest = calendarChoices(all, added: const {'phugpa'});
      final none = calendarChoices(
        all,
        added: const {'phugpa'},
        userTraditions: const [],
      );
      expect(_asMap(none), _asMap(guest));
    });

    test('a viewer sees a section per tradition of theirs', () {
      final choices = calendarChoices(
        all,
        added: const {'mahanikaya'},
        userTraditions: const ['pali', 'tibetan'],
      );
      expect(choices.map((t) => t.code), ['vajrayana', 'theravada']);
    });

    test('a calendar they have stays listed outside their traditions', () {
      final choices = calendarChoices(
        all,
        added: const {'mahanikaya', 'nyingmapa'},
        userTraditions: const ['pali'],
      );
      expect(choices.map((t) => t.code), ['vajrayana', 'theravada']);
    });

    test('each tradition has a default calendar', () {
      expect(
        {for (final t in all) t.code: defaultCalendarOf(t)},
        {
          'vajrayana': 'phugpa',
          'theravada': 'mahanikaya',
          'mahayana': 'chinese',
        },
      );
    });
  });

  group('calendars follow the viewer\'s traditions', () {
    const phugpaOnly = CalendarSelection(calendarTypes: ['phugpa']);

    test('first match: their traditions\' defaults replace Phugpa', () {
      final matched = phugpaOnly.matchTraditions(['theravada']);
      expect(matched.calendarTypes, ['mahanikaya']);
      expect(matched.traditions, ['theravada']);
    });

    test('first match keeps their Tibetan calendars first', () {
      const mine = CalendarSelection(calendarTypes: ['nyingmapa']);
      final matched = mine.matchTraditions(['mahayana', 'vajrayana']);
      expect(matched.calendarTypes, ['nyingmapa', 'chinese']);
      expect(matched.primaryType, 'nyingmapa');
    });

    test('taking up a tradition adds its default', () {
      final before = phugpaOnly.matchTraditions(['vajrayana']);
      final after = before.matchTraditions(['vajrayana', 'theravada']);
      expect(after.calendarTypes, ['phugpa', 'mahanikaya']);
    });

    test('taking up a tradition they have a calendar of adds nothing', () {
      const mine = CalendarSelection(
        calendarTypes: ['phugpa', 'myanmar'],
        traditions: ['vajrayana'],
      );
      expect(mine.matchTraditions(['vajrayana', 'theravada']).calendarTypes, [
        'phugpa',
        'myanmar',
      ]);
    });

    test('giving one up removes all its calendars', () {
      const mine = CalendarSelection(
        calendarTypes: ['phugpa', 'tsurphu', 'mahanikaya'],
        traditions: ['vajrayana', 'theravada'],
      );
      final matched = mine.matchTraditions(['theravada']);
      expect(matched.calendarTypes, ['mahanikaya']);
      expect(matched.primaryType, 'mahanikaya');
    });

    test('a calendar they removed by hand is not added back', () {
      const mine = CalendarSelection(
        calendarTypes: ['phugpa'],
        traditions: ['vajrayana', 'theravada'],
      );
      expect(mine.matchTraditions(['vajrayana', 'theravada']), mine);
    });

    test('space calendars stay, and something always remains', () {
      const mine = CalendarSelection(
        calendarTypes: ['chinese'],
        spaces: [CalendarSpace(id: 's1', name: 'Space')],
        traditions: ['mahayana'],
      );
      final matched = mine.matchTraditions(['theravada']);
      expect(matched.calendarTypes, ['mahanikaya']);
      expect(matched.spaces, mine.spaces);
    });

    test('no known tradition changes nothing', () {
      expect(phugpaOnly.matchTraditions(const []), phugpaOnly);
    });

    test('the match is kept with the calendars', () {
      final matched = phugpaOnly.matchTraditions(['vajrayana', 'mahayana']);
      final json = jsonDecode(jsonEncode(matched.toJson()));
      expect(json['traditions'], ['vajrayana', 'mahayana']);
      expect(CalendarSelection.fromJson(json), matched);
    });

    test('personal events stay on a Tibetan calendar', () async {
      final notifier = CalendarSelectionNotifier(_MemoryStorage());
      final container = ProviderContainer(
        overrides: [calendarSelectionProvider.overrideWith((ref) => notifier)],
      );
      addTearDown(container.dispose);
      await _settle();
      await notifier.addType('mahanikaya');
      await notifier.addType('tsurphu');
      await notifier.removeType('phugpa');
      expect(container.read(selectedCalendarTypeProvider), 'mahanikaya');
      expect(container.read(personalCalendarTypeProvider), 'tsurphu');
      await notifier.removeType('tsurphu');
      expect(container.read(personalCalendarTypeProvider), 'phugpa');
    });

    test('leaving the only group gives their tradition\'s default', () async {
      final notifier = CalendarSelectionNotifier(
        _MemoryStorage(),
        userId: 'me',
      );
      await _settle();
      notifier.applyUserTraditions(['chinese']);
      const space = CalendarSpace(id: 's1', name: 'Space');
      await notifier.addSpace(space);
      await notifier.removeType('chinese');
      expect(notifier.state.calendarTypes, isEmpty);
      notifier.syncSpaces(const []);
      expect(notifier.state.calendarTypes, ['chinese']);
      expect(notifier.state.spaces, isEmpty);
    });

    test('user tradition codes map to calendar traditions', () {
      expect(calendarTraditionsOf(['chinese', 'pali', 'tibetan', 'other']), [
        'mahayana',
        'theravada',
        'vajrayana',
      ]);
    });

    test('a Theravada viewer opens on the Thai calendar', () async {
      // Their traditions arrive after the calendar opened.
      final codes = _FixedTraditionCodes(null);
      final container = ProviderContainer(
        overrides: [
          storageServiceProvider.overrideWithValue(_MemoryStorage()),
          calendarPreferencesRemoteProvider.overrideWithValue(null),
          calendarViewerProvider.overrideWithValue((
            id: 'me',
            name: null,
            avatarUrl: null,
          )),
          userTraditionCodesProvider.overrideWith(() => codes),
        ],
      );
      addTearDown(container.dispose);
      container.read(calendarIntroVisibleProvider);
      await _settle();
      expect(container.read(selectedCalendarTypeProvider), 'phugpa');
      expect(container.read(calendarIntroVisibleProvider), isTrue);

      codes.setCodes(['pali']);
      await _settle();
      expect(container.read(selectedCalendarTypeProvider), 'mahanikaya');
      expect(container.read(showsAstrologyProvider), isFalse);
      // Matching isn't the viewer answering the first-visit card.
      expect(container.read(calendarIntroVisibleProvider), isTrue);
    });

    test('changing traditions later updates the calendars', () async {
      final codes = _FixedTraditionCodes(['tibetan']);
      final container = ProviderContainer(
        overrides: [
          storageServiceProvider.overrideWithValue(_MemoryStorage()),
          calendarPreferencesRemoteProvider.overrideWithValue(null),
          calendarViewerProvider.overrideWithValue((
            id: 'me',
            name: null,
            avatarUrl: null,
          )),
          userTraditionCodesProvider.overrideWith(() => codes),
        ],
      );
      addTearDown(container.dispose);
      container.read(calendarSelectionProvider);
      await container.read(userTraditionCodesProvider.future);
      await _settle();
      expect(container.read(calendarSelectionProvider).calendarTypes, [
        'phugpa',
      ]);

      codes.setCodes(['chinese', 'tibetan']);
      await _settle();
      expect(container.read(calendarSelectionProvider).calendarTypes, [
        'phugpa',
        'chinese',
      ]);

      codes.setCodes(['chinese']);
      await _settle();
      expect(container.read(calendarSelectionProvider).calendarTypes, [
        'chinese',
      ]);
    });
  });

  group('the viewer\'s calendars', () {
    test('default to Phugpa', () async {
      final notifier = CalendarSelectionNotifier(_MemoryStorage());
      await _settle();
      expect(notifier.state.calendarTypes, [defaultCalendarType]);
      expect(notifier.state.primaryType, defaultCalendarType);
    });

    test('carry over the single calendar stored before', () async {
      final notifier = CalendarSelectionNotifier(
        _MemoryStorage({StorageKeys.calendarType: 'nyingmapa'}),
      );
      await _settle();
      expect(notifier.state.calendarTypes, ['nyingmapa']);
    });

    test('a stored calendar the app no longer supports falls back', () async {
      final notifier = CalendarSelectionNotifier(
        _MemoryStorage({StorageKeys.calendarType: 'martian'}),
      );
      await _settle();
      expect(notifier.state.calendarTypes, [defaultCalendarType]);
    });

    test('add and remove calendars, saved here and to the account', () async {
      final storage = _MemoryStorage();
      final saved = <Map<String, dynamic>>[];
      final notifier = CalendarSelectionNotifier(
        storage,
        saveRemote: (json) async => saved.add(json),
      );
      await notifier.addType('nyingmapa');
      await notifier.addType('tsurphu');
      // Kept in the order added, the first is the grid's calendar.
      expect(notifier.state.calendarTypes, ['phugpa', 'nyingmapa', 'tsurphu']);
      await notifier.removeType('phugpa');
      expect(notifier.state.primaryType, 'nyingmapa');
      await notifier.addType('thai');
      expect(notifier.state.calendarTypes, ['nyingmapa', 'tsurphu']);

      expect(saved.last['types'], ['nyingmapa', 'tsurphu']);
      final restored = CalendarSelectionNotifier(storage);
      await _settle();
      expect(restored.state, notifier.state);
      expect(storage.values[StorageKeys.calendarIntroDismissed], isTrue);
    });

    test('quick changes reach the account in order, newest last', () async {
      final sent = <List<Object?>>[];
      final replies = <Completer<void>>[];
      final notifier = CalendarSelectionNotifier(
        _MemoryStorage(),
        saveRemote: (json) {
          sent.add(json['types'] as List<Object?>);
          final reply = Completer<void>();
          replies.add(reply);
          return reply.future;
        },
      );

      // Three taps, none waiting for the server.
      final first = notifier.addType('nyingmapa');
      final second = notifier.addType('tsurphu');
      final third = notifier.removeType('phugpa');
      await _settle();
      // One request at a time.
      expect(sent, [
        ['phugpa', 'nyingmapa'],
      ]);

      replies.single.complete();
      await _settle();
      // The two later taps go as one save of the newest selection.
      expect(sent, [
        ['phugpa', 'nyingmapa'],
        ['nyingmapa', 'tsurphu'],
      ]);
      replies.last.complete();
      await Future.wait([first, second, third]);
      expect(sent.last, notifier.state.calendarTypes);
    });

    test('a failed save does not stop the next one', () async {
      final sent = <List<Object?>>[];
      final notifier = CalendarSelectionNotifier(
        _MemoryStorage(),
        saveRemote: (json) async {
          sent.add(json['types'] as List<Object?>);
          if (sent.length == 1) throw Exception('offline');
        },
      );
      await notifier.addType('nyingmapa');
      await notifier.addType('tsurphu');
      expect(sent.last, ['phugpa', 'nyingmapa', 'tsurphu']);
    });

    test('the last calendar stays', () async {
      final notifier = CalendarSelectionNotifier(_MemoryStorage());
      await notifier.removeType('phugpa');
      expect(notifier.state.calendarTypes, ['phugpa']);

      const space = CalendarSpace(id: 's1', name: 'Dzongsar Shedra');
      await notifier.addSpace(space);
      await notifier.removeType('phugpa');
      expect(notifier.state.calendarTypes, isEmpty);
      expect(notifier.state.spaces, [space]);
      await notifier.removeSpace('s1');
      expect(notifier.state.spaces, [space]);
    });

    test('takes the account\'s calendars unless changed here first', () async {
      final notifier = CalendarSelectionNotifier(_MemoryStorage());
      notifier.adoptRemote({
        'types': ['nyingmapa'],
        'spaces': [
          {'id': 's1', 'name': 'Dzongsar Shedra'},
        ],
      });
      expect(notifier.state.calendarTypes, ['nyingmapa']);
      expect(notifier.state.spaces.single.name, 'Dzongsar Shedra');

      await notifier.addType('phugpa');
      notifier.adoptRemote({
        'types': ['tsurphu'],
      });
      expect(notifier.state.calendarTypes, ['nyingmapa', 'phugpa']);
    });

    test('adding a calendar never changes the main one', () async {
      final notifier = CalendarSelectionNotifier(
        _MemoryStorage({StorageKeys.calendarType: 'tsurphu'}),
      );
      await _settle();
      await notifier.addType('phugpa');
      expect(notifier.state.calendarTypes, ['tsurphu', 'phugpa']);
      expect(notifier.state.primaryType, 'tsurphu');
      // The stored order comes back as it was.
      expect(
        CalendarSelection.fromJson({
          'types': ['nyingmapa', 'phugpa', 'nyingmapa'],
        })!.calendarTypes,
        ['nyingmapa', 'phugpa'],
      );
    });

    test('each account keeps its own calendars', () async {
      final storage = _MemoryStorage();
      final viewer = StateProvider<String?>((ref) => 'a');
      final container = ProviderContainer(
        overrides: [
          storageServiceProvider.overrideWithValue(storage),
          calendarPreferencesRemoteProvider.overrideWithValue(null),
          calendarViewerProvider.overrideWith(
            (ref) => (id: ref.watch(viewer), name: null, avatarUrl: null),
          ),
        ],
      );
      addTearDown(container.dispose);
      container.listen(calendarSelectionProvider, (_, __) {});

      // A adds a group and changes calendars.
      final a = container.read(calendarSelectionProvider.notifier);
      await a.addSpace(const CalendarSpace(id: 's1', name: 'A\'s group'));
      await a.addType('nyingmapa');
      await a.removeType('phugpa');

      // B signs in on the same phone: none of A's calendars.
      container.read(viewer.notifier).state = 'b';
      await _settle();
      expect(
        container.read(calendarSelectionProvider),
        CalendarSelection.initial,
      );
      // B's account still applies, since B changed nothing here.
      container.read(calendarSelectionProvider.notifier).adoptRemote({
        'types': ['tsurphu'],
      });
      expect(container.read(calendarSelectionProvider).calendarTypes, [
        'tsurphu',
      ]);

      // Signed out: the guest doesn't see either account's.
      container.read(viewer.notifier).state = null;
      await _settle();
      expect(
        container.read(calendarSelectionProvider),
        CalendarSelection.initial,
      );

      // A again: A's calendars are back.
      container.read(viewer.notifier).state = 'a';
      await _settle();
      final back = container.read(calendarSelectionProvider);
      expect(back.calendarTypes, ['nyingmapa']);
      expect(back.spaces.single.name, 'A\'s group');
    });

    test('a slow local read does not undo the account\'s calendars', () async {
      final storage = _SlowStorage({
        CalendarSelectionNotifier.storageKeyFor('me'): jsonEncode({
          'types': ['phugpa'],
        }),
      });
      final notifier = CalendarSelectionNotifier(storage, userId: 'me');
      notifier.adoptRemote({
        'types': ['nyingmapa'],
      });
      storage.open();
      await _settle();
      await _settle();
      expect(notifier.state.calendarTypes, ['nyingmapa']);
    });

    test('knows whether the account was checked before a change', () async {
      final notifier = CalendarSelectionNotifier(
        _MemoryStorage(),
        userId: 'me',
      );
      expect(notifier.accountChecked, isFalse);
      // An account with no calendars saved still counts as read.
      notifier.adoptRemote(null);
      expect(notifier.accountChecked, isTrue);

      final changed = CalendarSelectionNotifier(_MemoryStorage(), userId: 'me');
      await changed.addType('tsurphu');
      expect(changed.accountChecked, isTrue);
    });

    testWidgets('choose calendars reads the account before it can be changed', (
      tester,
    ) async {
      final account = _SlowReadAccount();
      final container = ProviderContainer(
        overrides: [
          storageServiceProvider.overrideWithValue(_MemoryStorage()),
          calendarPreferencesRemoteProvider.overrideWithValue(account),
          calendarViewerProvider.overrideWithValue((
            id: 'me',
            name: null,
            avatarUrl: null,
          )),
          userTraditionCodesProvider.overrideWith(
            () => _FixedTraditionCodes(['tibetan']),
          ),
          calendarTypeChoicesProvider.overrideWithValue(
            const AsyncData(fallbackCalendarTraditions),
          ),
          calendarSpacesProvider.overrideWith((ref) async => const []),
        ],
      );
      addTearDown(container.dispose);
      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: const MaterialApp(
            locale: Locale('en'),
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: Scaffold(body: ChooseCalendarSheet()),
          ),
        ),
      );
      await tester.pump();

      // Opened from Settings on a new phone: no rows to tap until the
      // account answers.
      expect(account.reads, 1);
      expect(find.byType(CircularProgressIndicator), findsOneWidget);
      expect(find.text('Vajrayana'), findsNothing);

      account.answer({
        CalendarPreferencesRemote.calendarsKey: {
          'types': ['tsurphu'],
        },
      });
      await tester.pump();
      await tester.pump();

      expect(find.byType(CircularProgressIndicator), findsNothing);
      expect(find.text('Vajrayana'), findsOneWidget);
      expect(container.read(calendarSelectionProvider).calendarTypes, [
        'tsurphu',
      ]);
      // Anything sent back keeps the account's calendars, never this
      // phone's Phugpa default.
      final written =
          account.writes[CalendarPreferencesRemote.calendarsKey] as Map?;
      if (written != null) expect(written['types'], ['tsurphu']);
    });

    test('the account\'s birthday survives a slow local read', () async {
      final storage = _SlowStorage();
      final notifier = BirthdayNotifier(storage, userId: 'me');
      expect(notifier.state.loaded, isFalse);
      notifier.adoptRemote('1998-03-14');
      storage.open();
      await _settle();
      await _settle();
      expect(notifier.state, (date: DateTime(1998, 3, 14), loaded: true));
      expect(
        storage.values['${StorageKeys.calendarBirthday}_me'],
        '1998-03-14',
      );
    });

    test('without account data the stored birthday loads', () async {
      final storage = _SlowStorage({
        '${StorageKeys.calendarBirthday}_me': '2000-01-01',
      });
      final notifier = BirthdayNotifier(storage, userId: 'me');
      storage.open();
      await _settle();
      await _settle();
      expect(notifier.state, (date: DateTime(2000, 1, 1), loaded: true));
    });

    test('a birthday the account rejects goes back to what it was', () async {
      final storage = _MemoryStorage({
        '${StorageKeys.calendarBirthday}_me': '1998-03-14',
      });
      final account = _FakeAccount();
      final notifier = BirthdayNotifier(storage, userId: 'me', remote: account);
      await _settle();
      expect(notifier.state.date, DateTime(1998, 3, 14));

      account.fail = true;
      // Removing fails: the birthday stays, here and on the phone.
      expect(await notifier.save(null), isFalse);
      expect(notifier.state.date, DateTime(1998, 3, 14));
      expect(
        storage.values['${StorageKeys.calendarBirthday}_me'],
        '1998-03-14',
      );
      // Changing it fails the same way.
      expect(await notifier.save(DateTime(2001, 5, 6)), isFalse);
      expect(notifier.state.date, DateTime(1998, 3, 14));

      account.fail = false;
      expect(await notifier.save(null), isTrue);
      expect(notifier.state.date, isNull);
      expect(account.writes[CalendarPreferencesRemote.birthDateKey], isNull);
      expect(
        account.writes.containsKey(CalendarPreferencesRemote.birthDateKey),
        isTrue,
      );
      // Undo, rejected: still removed.
      account.fail = true;
      expect(await notifier.save(DateTime(1998, 3, 14)), isFalse);
      expect(notifier.state.date, isNull);
      expect(
        storage.values.containsKey('${StorageKeys.calendarBirthday}_me'),
        isFalse,
      );
    });

    test('leaving the only selected group falls back to the default', () async {
      final saved = <Map<String, dynamic>>[];
      final notifier = CalendarSelectionNotifier(
        _MemoryStorage(),
        saveRemote: (json) async => saved.add(json),
      );
      const group = CalendarSpace(id: 's1', name: 'Dzongsar Shedra');
      await notifier.addSpace(group);
      await notifier.removeType('phugpa');
      expect(notifier.state.spaces, [group]);
      expect(notifier.state.calendarTypes, isEmpty);

      // The viewer left the group.
      notifier.syncSpaces(const []);
      await _settle();
      expect(notifier.state, CalendarSelection.initial);
      // The account is told, so the group doesn't come back from it.
      expect(saved.last, CalendarSelection.initial.toJson());
    });

    test('leaving one of several groups keeps the others', () async {
      final notifier = CalendarSelectionNotifier(_MemoryStorage());
      const a = CalendarSpace(id: 'a', name: 'A');
      const b = CalendarSpace(id: 'b', name: 'B');
      await notifier.addSpace(a);
      await notifier.addSpace(b);
      await notifier.removeType('phugpa');
      notifier.syncSpaces(const [CalendarSpace(id: 'b', name: 'B renamed')]);
      expect(notifier.state.calendarTypes, isEmpty);
      expect(notifier.state.spaces.single.name, 'B renamed');
    });

    test('an unchecked list is cleaned on this device only', () async {
      final saved = <Map<String, dynamic>>[];
      final notifier = CalendarSelectionNotifier(
        _MemoryStorage({
          CalendarSelectionNotifier.storageKeyFor(null): jsonEncode({
            'types': ['phugpa'],
            'spaces': [
              {'id': 's1', 'name': 'Old group'},
            ],
          }),
        }),
        saveRemote: (json) async => saved.add(json),
      );
      await _settle();
      notifier.syncSpaces(const []);
      expect(notifier.state, CalendarSelection.initial);
      expect(saved, isEmpty);
    });

    group('overlapping birthday saves', () {
      final original = DateTime(1990, 1, 1);
      final a = DateTime(1998, 3, 14);
      final b = DateTime(2001, 5, 6);
      const key = '${StorageKeys.calendarBirthday}_me';

      Future<
        ({
          BirthdayNotifier notifier,
          _HeldAccount account,
          _MemoryStorage storage,
        })
      >
      build() async {
        final storage = _MemoryStorage({key: '1990-01-01'});
        final account = _HeldAccount();
        final notifier = BirthdayNotifier(
          storage,
          userId: 'me',
          remote: account,
        );
        await _settle();
        return (notifier: notifier, account: account, storage: storage);
      }

      test('both rejected: back to the account\'s birthday', () async {
        final (:notifier, :account, :storage) = await build();
        final savedA = notifier.save(a);
        final savedB = notifier.save(b);
        await _settle();
        // One write at a time: B waits for A.
        expect(account.writes.map((w) => w.$1), ['1998-03-14']);

        account.writes.single.$2.completeError(Exception('offline'));
        expect(await savedA, isFalse);
        // B is showing, so A's failure leaves it.
        expect(notifier.state.date, b);
        await _settle();
        expect(account.writes.last.$1, '2001-05-06');

        account.writes.last.$2.completeError(Exception('offline'));
        expect(await savedB, isFalse);
        // Neither was accepted: not A, but the one the account holds.
        expect(notifier.state.date, original);
        expect(storage.values[key], '1990-01-01');
      });

      test('A accepted, B rejected: back to A', () async {
        final (:notifier, :account, :storage) = await build();
        final savedA = notifier.save(a);
        final savedB = notifier.save(b);
        await _settle();
        account.writes.single.$2.complete();
        expect(await savedA, isTrue);
        await _settle();
        account.writes.last.$2.completeError(Exception('offline'));
        expect(await savedB, isFalse);
        expect(notifier.state.date, a);
        expect(storage.values[key], '1998-03-14');
      });
    });

    test('astrology only with a Vajrayana calendar', () {
      expect(CalendarSelection.initial.hasVajrayana, isTrue);
      const spacesOnly = CalendarSelection(
        calendarTypes: [],
        spaces: [CalendarSpace(id: 's1', name: 'Space')],
      );
      expect(spacesOnly.hasVajrayana, isFalse);
    });

    group('astrology follows the viewer\'s tradition', () {
      bool showsAstrology({String? userId, List<String>? traditions}) {
        final container = ProviderContainer(
          overrides: [
            storageServiceProvider.overrideWithValue(_MemoryStorage()),
            calendarPreferencesRemoteProvider.overrideWithValue(null),
            calendarViewerProvider.overrideWithValue((
              id: userId,
              name: null,
              avatarUrl: null,
            )),
            userTraditionCodesProvider.overrideWith(
              () => _FixedTraditionCodes(traditions),
            ),
          ],
        );
        addTearDown(container.dispose);
        return container.read(showsAstrologyProvider);
      }

      test('a Tibetan-tradition viewer gets it', () {
        expect(
          showsAstrology(userId: 'me', traditions: ['pali', 'tibetan']),
          isTrue,
        );
      });

      test('a viewer of another tradition, or none, gets the lunar card', () {
        expect(showsAstrology(userId: 'me', traditions: ['pali']), isFalse);
        expect(showsAstrology(userId: 'me', traditions: []), isFalse);
      });

      test('a guest gets it with a Tibetan calendar', () {
        expect(showsAstrology(), isTrue);
      });

      test('while the traditions first load, the calendar decides', () {
        expect(showsAstrology(userId: 'me'), isTrue);
      });
    });
  });

  group('switching calendars', () {
    final month = DateTime(2026, 11, 1);
    final day = DateTime(2026, 11, 10);

    /// Each calendar puts Nov 10 on its own lunar day, so the screen shows
    /// which calendar answered.
    const lunarDayOf = {'phugpa': 20, 'tsurphu': 21, 'chinese': 7};

    ({ProviderContainer container, _CalendarServer server}) build({
      bool hold = false,
    }) {
      final server = _CalendarServer(lunarDayOf, hold: hold);
      final container = ProviderContainer(
        overrides: [
          storageServiceProvider.overrideWithValue(_MemoryStorage()),
          dioProvider.overrideWithValue(Dio()..interceptors.add(server)),
          screenCacheStoreProvider.overrideWithValue(FakeScreenCacheStore()),
          calendarPreferencesRemoteProvider.overrideWithValue(null),
          calendarViewerProvider.overrideWithValue((
            id: 'me',
            name: 'Tenzin',
            avatarUrl: null,
          )),
        ],
      );
      addTearDown(container.dispose);
      // What the open calendar screen and Repeats sheet keep alive.
      container.listen(resolvedDayProvider(day), (_, __) {});
      container.listen(monthEventsProvider(month), (_, __) {});
      container.listen(personalRepeatOptionsProvider(day), (_, __) {});
      return (container: container, server: server);
    }

    /// Adds [code] and removes the others, so it becomes the main calendar.
    Future<void> switchTo(ProviderContainer c, String code) async {
      final notifier = c.read(calendarSelectionProvider.notifier);
      await notifier.addType(code);
      for (final other in [
        ...c.read(calendarSelectionProvider).calendarTypes,
      ]) {
        if (other != code) await notifier.removeType(other);
      }
    }

    int shownLunarDay(ProviderContainer c) =>
        c.read(resolvedDayProvider(day)).lunarDay;

    int? feedLunarDay(ProviderContainer c) =>
        c
            .read(monthEventsProvider(month))
            .where((e) => e.eventId == 'p1')
            .singleOrNull
            ?.lunarDay;

    int? repeatDay(ProviderContainer c) =>
        c.read(personalRepeatOptionsProvider(day)).valueOrNull?.single.day;

    test(
      'refetches months, the feed and repeat choices in the new calendar',
      () async {
        final (:container, :server) = build();
        await pumpEventQueue();
        expect(shownLunarDay(container), 20);
        expect(feedLunarDay(container), 20);
        expect(repeatDay(container), 20);
        expect(server.typesAsked, {'phugpa'});

        server.requests.clear();
        await switchTo(container, 'tsurphu');
        await pumpEventQueue();

        expect(
          server.pathsAsked('tsurphu'),
          containsAll(<String>[
            '/calendar/2026/11',
            '/users/me/calendar',
            '/users/me/calendar-events/repeat-options',
          ]),
        );
        expect(server.typesAsked, {'tsurphu'});
        expect(shownLunarDay(container), 21);
        expect(feedLunarDay(container), 21);
        expect(repeatDay(container), 21);
      },
    );

    test(
      'astrology is dated in the Tibetan calendar, not the main one',
      () async {
        final (:container, :server) = build();
        container.listen(astrologyLunarDayProvider(day), (_, __) {});
        await pumpEventQueue();
        // A Tibetan main calendar: astrology shows its day.
        expect(container.read(astrologyLunarDayProvider(day)).lunarDay, 20);

        // Chinese becomes the main calendar, Phugpa stays added.
        final notifier = container.read(calendarSelectionProvider.notifier);
        await notifier.addType('chinese');
        await notifier.removeType('phugpa');
        await notifier.addType('phugpa');
        expect(container.read(calendarSelectionProvider).calendarTypes, [
          'chinese',
          'phugpa',
        ]);
        await pumpEventQueue();

        expect(shownLunarDay(container), 7);
        expect(container.read(astrologyLunarDayProvider(day)).lunarDay, 20);
      },
    );

    test(
      'a late answer in the old calendar does not replace the new one',
      () async {
        final (:container, :server) = build(hold: true);
        await pumpEventQueue();
        expect(server.pathsAsked('phugpa'), isNotEmpty);

        await switchTo(container, 'tsurphu');
        await pumpEventQueue();

        server.answer('tsurphu');
        await pumpEventQueue();
        expect(shownLunarDay(container), 21);
        expect(feedLunarDay(container), 21);
        expect(repeatDay(container), 21);

        // The Phugpa requests sent before the switch finish last.
        server.answer('phugpa');
        await pumpEventQueue();
        expect(shownLunarDay(container), 21);
        expect(feedLunarDay(container), 21);
        expect(repeatDay(container), 21);
      },
    );
  });
}

/// Answers the calendar, feed and repeat-options endpoints in whichever
/// calendar each request asks for. With [hold], requests wait for [answer].
class _CalendarServer extends Interceptor {
  _CalendarServer(this.lunarDayOf, {this.hold = false});

  final Map<String, int> lunarDayOf;
  final bool hold;
  final requests = <RequestOptions>[];
  final _held = <(RequestOptions, RequestInterceptorHandler)>[];

  Set<String> get typesAsked => {
    for (final r in requests)
      if (r.queryParameters['calendar_type'] case final String type) type,
  };

  List<String> pathsAsked(String calendarType) => [
    for (final r in requests)
      if (r.queryParameters['calendar_type'] == calendarType) r.path,
  ];

  /// Answers every held request for [calendarType].
  void answer(String calendarType) {
    final ready =
        _held
            .where((h) => h.$1.queryParameters['calendar_type'] == calendarType)
            .toList();
    for (final h in ready) {
      _held.remove(h);
      _resolve(h.$1, h.$2);
    }
  }

  @override
  void onRequest(RequestOptions options, RequestInterceptorHandler handler) {
    requests.add(options);
    if (hold) {
      _held.add((options, handler));
    } else {
      _resolve(options, handler);
    }
  }

  void _resolve(RequestOptions options, RequestInterceptorHandler handler) {
    final type = options.queryParameters['calendar_type'] as String?;
    final lunarDay = lunarDayOf[type] ?? 1;
    final Object data = switch (options.path) {
      '/calendar/2026/11' => {
        'year': 2026,
        'month': 11,
        'days': [
          {
            'gregorian_date': '2026-11-10',
            'lunar_day': lunarDay,
            'lunar_month': {'month': 9},
          },
        ],
      },
      '/users/me/calendar' => {
        'has_more': false,
        'items': [
          {
            'kind': 'PERSONAL',
            'id': 'p1',
            'date': '2026-11-10',
            'title': 'Birthday',
            'all_day': true,
            'repeat': 'MONTHLY_LUNAR',
            'repeat_day': lunarDay,
            'lunar_day': lunarDay,
          },
        ],
      },
      '/users/me/calendar-events/repeat-options' => {
        'options': [
          {
            'repeat': 'MONTHLY_LUNAR',
            'day': lunarDay,
            'next_dates': ['2026-12-09'],
          },
        ],
      },
      _ when options.path.startsWith('/calendar/') => {'days': <Object>[]},
      _ => <String, Object>{},
    };
    handler.resolve(
      Response(requestOptions: options, statusCode: 200, data: data),
    );
  }
}
