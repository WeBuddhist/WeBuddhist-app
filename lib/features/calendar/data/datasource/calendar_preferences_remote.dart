import 'package:flutter_pecha/features/reader/data/datasource/user_settings_remote_datasource.dart';

/// The calendar's part of `/users/me/settings` `preferences`: the viewer's
/// calendars, birthday and country. The server merges `preferences` by
/// top-level key, so writing one key leaves the reader's and others' keys
/// alone.
class CalendarPreferencesRemote {
  CalendarPreferencesRemote(this._settings);

  final UserSettingsRemoteDatasource _settings;

  /// `{"types": ["phugpa"], "spaces": [{"id", "name", "avatar_url"}]}`.
  static const calendarsKey = 'calendars';

  /// `yyyy-MM-dd`; absent when no birthday is saved.
  static const birthDateKey = 'birth_date';

  /// Upper-case country code, e.g. `IN`; absent when no country is saved.
  /// Used to personalize calendars, traditions and content.
  static const countryKey = 'country';

  Future<Map<String, dynamic>> read() async =>
      (await _settings.fetch()).preferences;

  /// A null value removes the key.
  Future<void> write(String key, Object? value) =>
      _settings.patchPreferences({key: value});
}
