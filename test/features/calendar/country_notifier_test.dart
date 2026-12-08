import 'dart:async';

import 'package:flutter_pecha/core/storage/storage_keys.dart';
import 'package:flutter_pecha/core/storage/storage_service.dart';
import 'package:flutter_pecha/features/calendar/data/datasource/calendar_preferences_remote.dart';
import 'package:flutter_pecha/features/calendar/presentation/providers/calendar_type_providers.dart';
import 'package:flutter_test/flutter_test.dart';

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
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

/// Storage whose reads wait for [open], like a cold start.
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

Future<void> _settle() => Future<void>.delayed(Duration.zero);

const _key = '${StorageKeys.profileCountry}_me';

void main() {
  group('CountryNotifier', () {
    test('reads codes in any case and rejects anything else', () {
      final notifier = CountryNotifier(_MemoryStorage(), userId: null);
      expect(notifier.decode('IN'), 'IN');
      expect(notifier.decode(' np '), 'NP');
      expect(notifier.decode('tib'), 'TIB');
      expect(notifier.decode('India'), isNull);
      expect(notifier.decode('I'), isNull);
      expect(notifier.decode(''), isNull);
      expect(notifier.decode(42), isNull);
      expect(notifier.decode(null), isNull);
    });

    test('a guest has nothing to load and cannot save', () async {
      final account = _FakeAccount();
      final notifier = CountryNotifier(
        _MemoryStorage(),
        userId: null,
        remote: account,
      );
      expect(notifier.state, (value: null, loaded: true));
      expect(await notifier.save('IN'), isFalse);
      expect(notifier.state.value, isNull);
      expect(account.writes, isEmpty);
    });

    test('without account data the stored country loads', () async {
      final storage = _SlowStorage({_key: 'NP'});
      final notifier = CountryNotifier(storage, userId: 'me');
      expect(notifier.state.loaded, isFalse);
      storage.open();
      await _settle();
      await _settle();
      expect(notifier.state, (value: 'NP', loaded: true));
    });

    test('the account\'s country survives a slow local read', () async {
      final storage = _SlowStorage({_key: 'NP'});
      final notifier = CountryNotifier(storage, userId: 'me');
      notifier.adoptRemote('in');
      storage.open();
      await _settle();
      await _settle();
      expect(notifier.state, (value: 'IN', loaded: true));
      expect(storage.values[_key], 'IN');
    });

    test('a malformed account value clears the country', () async {
      final storage = _MemoryStorage({_key: 'NP'});
      final notifier = CountryNotifier(storage, userId: 'me');
      await _settle();
      notifier.adoptRemote('Nepal');
      await _settle();
      expect(notifier.state, (value: null, loaded: true));
      expect(storage.values.containsKey(_key), isFalse);
    });

    test('a change made here wins over the account answering later', () async {
      final notifier = CountryNotifier(
        _MemoryStorage(),
        userId: 'me',
        remote: _FakeAccount(),
      );
      await _settle();
      expect(await notifier.save('BT'), isTrue);
      notifier.adoptRemote('IN');
      expect(notifier.state.value, 'BT');
    });

    test('saves to the account and the device, normalized', () async {
      final storage = _MemoryStorage();
      final account = _FakeAccount();
      final notifier = CountryNotifier(storage, userId: 'me', remote: account);
      await _settle();

      expect(await notifier.save(' in '), isTrue);
      expect(notifier.state, (value: 'IN', loaded: true));
      expect(account.writes[CalendarPreferencesRemote.countryKey], 'IN');
      expect(storage.values[_key], 'IN');

      expect(await notifier.save(null), isTrue);
      expect(notifier.state.value, isNull);
      expect(
        account.writes.containsKey(CalendarPreferencesRemote.countryKey),
        isTrue,
      );
      expect(account.writes[CalendarPreferencesRemote.countryKey], isNull);
      expect(storage.values.containsKey(_key), isFalse);
    });

    test('a country the account rejects goes back to what it was', () async {
      final storage = _MemoryStorage({_key: 'IN'});
      final account = _FakeAccount()..fail = true;
      final notifier = CountryNotifier(storage, userId: 'me', remote: account);
      await _settle();

      expect(await notifier.save('NP'), isFalse);
      expect(notifier.state.value, 'IN');
      expect(storage.values[_key], 'IN');

      expect(await notifier.save(null), isFalse);
      expect(notifier.state.value, 'IN');
      expect(storage.values[_key], 'IN');
    });

    test('overlapping saves reach the account in order; a rejected later one '
        'goes back to the accepted earlier one', () async {
      final storage = _MemoryStorage({_key: 'IN'});
      final account = _HeldAccount();
      final notifier = CountryNotifier(storage, userId: 'me', remote: account);
      await _settle();

      final savedA = notifier.save('NP');
      final savedB = notifier.save('BT');
      await _settle();
      // One write at a time: B waits for A.
      expect(account.writes.map((w) => w.$1), ['NP']);

      account.writes.single.$2.complete();
      expect(await savedA, isTrue);
      // B is showing, so A's success leaves it.
      expect(notifier.state.value, 'BT');
      await _settle();
      expect(account.writes.last.$1, 'BT');

      account.writes.last.$2.completeError(Exception('offline'));
      expect(await savedB, isFalse);
      expect(notifier.state.value, 'NP');
      expect(storage.values[_key], 'NP');
    });
  });
}
