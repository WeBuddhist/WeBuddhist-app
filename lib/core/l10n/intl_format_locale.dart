import 'package:flutter/widgets.dart';
import 'package:intl/intl.dart';

/// A locale name safe to pass to `intl`'s [DateFormat] and [NumberFormat].
///
/// `intl` ships no date/number symbol data for some app locales (notably `bo`,
/// Tibetan), so `NumberFormat.decimalPattern('bo')` throws
/// `Invalid locale "bo"`. We fall back to `en` when the active locale is
/// unsupported — mirroring what [MaterialLocalizationsBo] does for Material
/// widgets.
String intlFormatLocale(String locale) {
  final canonical = Intl.canonicalizedLocale(locale);
  return DateFormat.localeExists(canonical) ? canonical : 'en';
}

/// [intlFormatLocale] for the active [BuildContext] locale.
String intlFormatLocaleOf(BuildContext context) {
  return intlFormatLocale(Localizations.localeOf(context).toString());
}

/// Hour and minute in [locale]'s clock — use instead of [DateFormat.jm].
///
/// `intl`'s Marathi (`mr`) day periods are the single letters `a` / `p`, so
/// `jm` prints "६:०० p", which reads as a typo. Where a day period is one
/// letter, this uses the locale's 24-hour clock instead ("१८:००").
DateFormat clockTimeFormat(String locale) {
  final DateFormat format = DateFormat.jm(locale);
  final bool letterDayPeriod = format.dateSymbols.AMPMS.any(
    (String period) => period.length < 2,
  );
  return letterDayPeriod ? DateFormat.Hm(locale) : format;
}
