import 'package:flutter_pecha/core/storage/storage_service.dart';
import 'package:flutter_pecha/core/utils/app_logger.dart';
import 'package:flutter_pecha/features/calendar/data/datasource/calendar_preferences_remote.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

final _logger = AppLogger('AccountPreferenceNotifier');

/// One value of the viewer's account `preferences`. [loaded] is false until
/// the stored value has been read.
typedef AccountPreferenceState<T> = ({T? value, bool loaded});

/// One key of the account's `preferences` (`/users/me/settings`), also kept on
/// this device per account so it shows before the account answers.
///
/// A save shows at once. When the account rejects it, and nothing newer was
/// set meanwhile, the value goes back to the one the account still holds.
abstract class AccountPreferenceNotifier<T>
    extends StateNotifier<AccountPreferenceState<T>> {
  AccountPreferenceNotifier(this._storage, {required this.userId, this.remote})
    : super((value: null, loaded: userId == null)) {
    if (userId != null) _load();
  }

  final StorageService _storage;
  final String? userId;
  final CalendarPreferencesRemote? remote;

  /// The key in the account's `preferences`.
  String get preferenceKey;

  /// The key on this device; the user id is appended.
  String get storageKey;

  /// The stored or account form → a value; null when absent or malformed.
  T? decode(Object? raw);

  /// A value → the form stored on this device and in the account.
  String encode(T value);

  /// Set once the viewer saves or removes a value here.
  bool _changed = false;

  /// Set once the account's value is applied.
  bool _fromAccount = false;

  /// A local read finishing after either of these is older: it must not
  /// replace what the viewer or their account set.
  bool get _localIsStale => _changed || _fromAccount;

  /// The value the account holds, as far as this device knows: read from the
  /// account, or the last one it accepted. A rejected save goes back to it,
  /// never to another unconfirmed value.
  T? _confirmed;

  /// Set once [_confirmed] came from the account rather than this device.
  bool _confirmedByAccount = false;

  /// Account writes run one at a time, so they reach it in the order made.
  Future<void> _writes = Future.value();

  String get _key => '${storageKey}_$userId';

  Future<void> _load() async {
    try {
      final stored = decode(await _storage.get<String>(_key));
      // This device's copy is the best guess until the account answers.
      if (!_confirmedByAccount) _confirmed = stored;
      if (mounted && !_localIsStale) state = (value: stored, loaded: true);
    } catch (e, stackTrace) {
      _logger.error('Failed to read $preferenceKey', e, stackTrace);
      if (mounted && !_localIsStale) state = (value: null, loaded: true);
    }
  }

  /// Takes the value saved in the account, unless it changed here first.
  void adoptRemote(Object? raw) {
    if (!mounted || _changed || userId == null) return;
    _fromAccount = true;
    final value = decode(raw);
    _confirmed = value;
    _confirmedByAccount = true;
    if (value == state.value && state.loaded) return;
    state = (value: value, loaded: true);
    _storeLocally(value);
  }

  /// Saves [value]; null removes it. Returns false when the account rejects
  /// it.
  Future<bool> save(T? value) async {
    if (userId == null) return false;
    _changed = true;
    // Saved as it will be read back, so state and storage agree.
    final normalized = value == null ? null : decode(encode(value));
    state = (value: normalized, loaded: true);
    final stored = _storeLocally(normalized);
    final remote = this.remote;
    if (remote == null) {
      _confirmed = normalized;
      await stored;
      return true;
    }
    final write = _writes.then(
      (_) => remote.write(
        preferenceKey,
        normalized == null ? null : encode(normalized),
      ),
    );
    // The next write waits for this one, whatever its outcome.
    _writes = write.then((_) {}, onError: (Object _) {});
    try {
      await write;
      _confirmed = normalized;
      _confirmedByAccount = true;
      await stored;
      return true;
    } catch (e, stackTrace) {
      _logger.error('Failed to save $preferenceKey', e, stackTrace);
      await stored;
      if (mounted && state.value == normalized) {
        final confirmed = _confirmed;
        state = (value: confirmed, loaded: true);
        await _storeLocally(confirmed);
      }
      return false;
    }
  }

  Future<void> _storeLocally(T? value) async {
    try {
      if (value == null) {
        await _storage.delete(_key);
      } else {
        await _storage.set<String>(_key, encode(value));
      }
    } catch (e, stackTrace) {
      _logger.error('Failed to store $preferenceKey', e, stackTrace);
    }
  }
}
