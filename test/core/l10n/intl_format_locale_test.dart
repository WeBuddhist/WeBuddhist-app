import 'package:flutter_pecha/core/l10n/intl_format_locale.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:intl/intl.dart';

void main() {
  // The app's Material localizations load this at startup.
  setUpAll(initializeDateFormatting);

  test('falls back to en for Tibetan, which intl has no symbols for', () {
    expect(intlFormatLocale('bo'), 'en');
  });

  test('keeps Marathi, which intl has symbols for', () {
    final String locale = intlFormatLocale('mr');
    expect(locale, 'mr');

    final DateTime date = DateTime(2026, 11, 30);
    expect(DateFormat.yMMMd(locale).format(date), isNotEmpty);
    expect(NumberFormat.decimalPattern(locale).format(1316), isNotEmpty);
  });

  group('clockTimeFormat', () {
    final DateTime sixPm = DateTime(2026, 11, 30, 18);

    test('Marathi uses its 24-hour clock, not the one-letter "p"', () {
      expect(clockTimeFormat('mr').format(sixPm), '१८:००');
    });

    test('every other app locale keeps its own jm clock', () {
      for (final String locale in <String>[
        'en',
        'zh',
        'zh_Hans',
        'hi',
        'mn',
        'ne',
        'th',
        'my',
        'vi',
      ]) {
        expect(
          clockTimeFormat(locale).pattern,
          DateFormat.jm(locale).pattern,
          reason: locale,
        );
      }
    });
  });
}
