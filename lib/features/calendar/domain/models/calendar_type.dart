/// The calendars a viewer can pick from, grouped by tradition, as served by
/// `GET /calendar/types`: e.g. `vajrayana` → `phugpa`, `tsurphu`, `nyingmapa`.
///
/// Codes stay raw API strings; labels come from `calendar_type_l10n.dart`.
class CalendarTradition {
  const CalendarTradition({required this.code, required this.types});

  /// `vajrayana`, `theravada`, `mahayana`, …
  final String code;

  /// Calendar type codes in the order the API lists them.
  final List<String> types;

  static List<CalendarTradition> listFromJson(Object? json) {
    if (json is! List) {
      throw FormatException('Calendar types: expected a list', json);
    }
    final traditions = <CalendarTradition>[];
    for (final row in json) {
      if (row is! Map) continue;
      final code = row['tradition'];
      final types = row['types'];
      if (code is! String || code.isEmpty || types is! List) continue;
      traditions.add(
        CalendarTradition(
          code: code,
          types: types
              .whereType<String>()
              .where((t) => t.isNotEmpty)
              .toList(growable: false),
        ),
      );
    }
    return traditions;
  }
}

/// The calendar used until the viewer picks another; also the backend default.
const defaultCalendarType = 'phugpa';

/// Calendars whose days follow the Tibetan lunar calendar: the Vajrayana
/// calendars. Only these get practice days, Losar and astrology.
const vajrayanaCalendarTypes = <String>{'phugpa', 'tsurphu', 'nyingmapa'};

bool isVajrayanaCalendar(String code) => vajrayanaCalendarTypes.contains(code);

/// Astrology is one per tradition: every Vajrayana viewer gets it from the
/// Nyingma calendar, whichever calendars they added.
const astrologyCalendarType = 'nyingmapa';

/// The calendar tradition of the Tibetan calendars (`GET /calendar/types`).
const vajrayanaTradition = 'vajrayana';

/// Each tradition's default calendar: the first `GET /calendar/types` lists.
const defaultCalendarByTradition = <String, String>{
  vajrayanaTradition: 'phugpa',
  'theravada': 'mahanikaya',
  'mahayana': 'chinese',
};

/// The default calendar of [tradition]: its listed default, else its first
/// supported calendar.
String? defaultCalendarOf(CalendarTradition tradition) {
  final listed = defaultCalendarByTradition[tradition.code];
  if (listed != null && tradition.types.contains(listed)) return listed;
  for (final type in tradition.types) {
    if (supportedCalendarTypes.contains(type)) return type;
  }
  return null;
}

/// Calendar types the backend computes days for (its `CalendarType` enum).
/// A code `GET /calendar/types` lists beyond these stays hidden until it is
/// added here.
const supportedCalendarTypes = <String>{
  'phugpa',
  'tsurphu',
  'nyingmapa',
  'mahanikaya',
  'myanmar',
  'chinese',
};

/// Every supported calendar by tradition, as `GET /calendar/types` serves
/// them. What the picker offers when that can't be reached, and how the app
/// knows a calendar's tradition without it.
const fallbackCalendarTraditions = <CalendarTradition>[
  CalendarTradition(
    code: vajrayanaTradition,
    types: ['phugpa', 'tsurphu', 'nyingmapa'],
  ),
  CalendarTradition(code: 'theravada', types: ['mahanikaya', 'myanmar']),
  CalendarTradition(code: 'mahayana', types: ['chinese']),
];

/// The tradition [calendarType] belongs to, e.g. `myanmar` → `theravada`.
String? calendarTraditionOfType(String calendarType) {
  for (final tradition in fallbackCalendarTraditions) {
    if (tradition.types.contains(calendarType)) return tradition.code;
  }
  return null;
}

/// User traditions (`GET /users/me/traditions`, codes from `GET /traditions`)
/// → the matching calendar tradition.
const calendarTraditionByUserTradition = <String, String>{
  'tibetan': vajrayanaTradition,
  'pali': 'theravada',
  'chinese': 'mahayana',
};

/// The calendar traditions of [userTraditions] (codes from `GET /traditions`),
/// in the order given. Codes without a calendar tradition are skipped.
List<String> calendarTraditionsOf(Iterable<String> userTraditions) {
  final seen = <String>{};
  return [
    for (final code in userTraditions)
      if (calendarTraditionByUserTradition[code] case final mapped?)
        if (seen.add(mapped)) mapped,
  ];
}

/// The traditions and calendars the "Choose calendars" sheet lists, one
/// section per tradition.
///
/// Only [supportedCalendarTypes] are offered, and traditions left with none
/// are dropped. With [userTraditions] (codes from `GET /traditions`), only the
/// viewer's traditions are listed, plus any holding a calendar in [added], so
/// a calendar they have can always be removed. If that leaves nothing, every
/// supported calendar is listed.
List<CalendarTradition> calendarChoices(
  List<CalendarTradition> all, {
  required Set<String> added,
  Iterable<String>? userTraditions,
}) {
  final supported = [
    for (final tradition in all)
      CalendarTradition(
        code: tradition.code,
        types: tradition.types
            .where(supportedCalendarTypes.contains)
            .toList(growable: false),
      ),
  ].where((t) => t.types.isNotEmpty).toList(growable: false);

  if (userTraditions == null || userTraditions.isEmpty) return supported;

  final wanted = calendarTraditionsOf(userTraditions).toSet();
  final mine = supported
      .where((t) => wanted.contains(t.code) || t.types.any(added.contains))
      .toList(growable: false);
  return mine.isEmpty ? supported : mine;
}
