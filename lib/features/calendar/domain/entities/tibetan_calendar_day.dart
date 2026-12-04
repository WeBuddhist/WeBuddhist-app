import 'package:flutter_pecha/features/calendar/domain/entities/calendar_day_info.dart';
import 'package:flutter_pecha/features/calendar/domain/tibetan_calendar_service.dart';

/// A resolved calendar day for display — produced either from the backend
/// (`/calendar/...`) or, when offline/unavailable, from the local
/// [TibetanCalendarService]. The UI depends only on this entity, so the two
/// sources are interchangeable.
class TibetanCalendarDay {
  /// Gregorian date this lunar day maps to. Null only for an *omitted* lunar
  /// day (the backend returns `gregorian_date: null` for skipped days); such
  /// days never appear in the Gregorian grid.
  final DateTime? gregorianDate;

  /// Lunar day, 1–30.
  final int lunarDay;

  /// Lunar month, 1–12.
  final int lunarMonth;

  /// Localized/elemental year name, e.g. "Fire Male Horse". May be empty if
  /// unavailable.
  final String yearDesignation;

  /// Elemental month name, e.g. "Iron Male Dragon". May be empty (the offline
  /// engine does not currently provide a month designation).
  final String monthDesignation;

  /// True when this is an omitted (skipped) lunar day — has no Gregorian date.
  final bool isOmitted;

  /// Tibetan year number, e.g. 2153. Null when unknown.
  final int? tibetanYear;

  /// Practice days, holidays and anniversaries the calendar marks on this day.
  /// Empty from the offline engine and for calendars that don't list them.
  final List<CalendarObservance> observances;

  /// General astrology. Null when the calendar doesn't serve it.
  final DayAstrology? astrology;

  /// Lunar mansion, e.g. "mon gru". Null when not served.
  final String? lunarMansion;

  /// The day's element pair from the summary, e.g. "Wind-Earth".
  final String? elementCombo;

  /// Solar term, e.g. "Fire-Bird · Dou".
  final String? solarTerm;

  /// The eve of an Uposatha (observance) day, which the Myanmar calendar
  /// marks.
  final bool isUposathaEve;

  const TibetanCalendarDay({
    required this.gregorianDate,
    required this.lunarDay,
    required this.lunarMonth,
    this.yearDesignation = '',
    this.monthDesignation = '',
    this.isOmitted = false,
    this.tibetanYear,
    this.observances = const [],
    this.astrology,
    this.lunarMansion,
    this.elementCombo,
    this.solarTerm,
    this.isUposathaEve = false,
  });

  /// Builds a day from the local engine for [date]. Used as the offline
  /// fallback and as the instant value before backend data arrives.
  factory TibetanCalendarDay.fromEngine(
    DateTime date,
    TibetanCalendarService service,
  ) {
    final tib = service.fromWestern(date);
    final year = service.yearInfo(tib.year);
    return TibetanCalendarDay(
      gregorianDate: DateTime(date.year, date.month, date.day),
      lunarDay: tib.day,
      lunarMonth: tib.month,
      // Engine exposes the year's element/gender/animal; format to match the
      // backend's "Element Gender Animal" designation style.
      yearDesignation: '${year.element} ${year.gender} ${year.animal}'.trim(),
      isOmitted: tib.isSkippedDay,
      tibetanYear: tib.year,
    );
  }

  @override
  String toString() =>
      'TibetanCalendarDay($gregorianDate, lunar $lunarMonth/$lunarDay, '
      '$yearDesignation${isOmitted ? ', omitted' : ''})';
}
