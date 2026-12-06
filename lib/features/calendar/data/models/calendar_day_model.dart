import 'package:flutter_pecha/features/calendar/domain/entities/calendar_day_info.dart';
import 'package:flutter_pecha/features/calendar/domain/entities/tibetan_calendar_day.dart';

/// Parses a single day from the calendar API (a tradition calendar's day, or a
/// space calendar's day) and maps it to the domain [TibetanCalendarDay].
class CalendarDayModel {
  final String? gregorianDate;
  final int lunarDay;
  final int lunarMonth;
  final String? monthDesignation;
  final String? yearDesignation;
  final int? tibetanYear;
  final String? daySummary;
  final Map<String, dynamic>? solar;
  final List<Map<String, dynamic>> events;
  final Map<String, dynamic>? details;

  /// `uposatha.type`: `full`, `new`, `waxing`, `waning`, or `eve` (Myanmar).
  final String? uposathaType;

  const CalendarDayModel({
    required this.gregorianDate,
    required this.lunarDay,
    required this.lunarMonth,
    this.monthDesignation,
    this.yearDesignation,
    this.tibetanYear,
    this.daySummary,
    this.solar,
    this.events = const [],
    this.details,
    this.uposathaType,
  });

  factory CalendarDayModel.fromJson(Map<String, dynamic> json) {
    final lunarMonth = json['lunar_month'] as Map<String, dynamic>?;
    final newYear = json['new_year'] as Map<String, dynamic>?;
    final rawEvents = json['events'];
    final details = json['details'];
    final solar = json['solar'];
    final uposatha = json['uposatha'];
    return CalendarDayModel(
      gregorianDate: json['gregorian_date'] as String?,
      lunarDay: (json['lunar_day'] as num).toInt(),
      lunarMonth: ((lunarMonth?['month']) as num?)?.toInt() ?? 0,
      monthDesignation: lunarMonth?['designation'] as String?,
      yearDesignation: newYear?['designation'] as String?,
      tibetanYear: int.tryParse('${newYear?['year'] ?? ''}'),
      daySummary: json['day_summary'] as String?,
      solar: solar is Map ? Map<String, dynamic>.from(solar) : null,
      events: [
        if (rawEvents is List)
          for (final event in rawEvents)
            if (event is Map) Map<String, dynamic>.from(event),
      ],
      details: details is Map ? Map<String, dynamic>.from(details) : null,
      uposathaType: uposatha is Map ? uposatha['type'] as String? : null,
    );
  }

  TibetanCalendarDay toEntity() {
    final raw = gregorianDate;
    final date = (raw == null || raw.isEmpty) ? null : DateTime.tryParse(raw);
    final summary = parseDaySummary(daySummary);
    return TibetanCalendarDay(
      gregorianDate:
          date == null ? null : DateTime(date.year, date.month, date.day),
      lunarDay: lunarDay,
      lunarMonth: lunarMonth,
      yearDesignation: formatDesignation(yearDesignation),
      monthDesignation: formatDesignation(monthDesignation),
      isOmitted: date == null,
      tibetanYear: tibetanYear,
      observances: _observances(),
      astrology: _astrology(),
      lunarMansion: summary.mansion,
      elementCombo: summary.combo,
      solarTerm: _solarTerm(),
      // The Uposatha days themselves come as events.
      isUposathaEve: uposathaType == 'eve',
    );
  }

  List<CalendarObservance> _observances() {
    final observances = <CalendarObservance>[];
    final practice = details?['auspicious_day'];
    if (practice is Map) {
      final name = LocalizedText.fromJson(
        practice['name_en'],
        practice['name_bo'],
      );
      if (name != null) {
        observances.add(
          CalendarObservance(
            name: name,
            description: LocalizedText.fromJson(
              practice['short_description_en'],
              practice['short_description_bo'],
            ),
            isPracticeDay: true,
          ),
        );
      }
    }
    for (final event in events) {
      final name = LocalizedText.fromJson(
        event['name_en'],
        event['name_bo'],
        event['name_zh'],
      );
      if (name == null) continue;
      observances.add(
        CalendarObservance(
          name: name,
          description: LocalizedText.fromJson(
            event['details_en'],
            event['details_bo'],
          ),
        ),
      );
    }
    return observances;
  }

  DayAstrology? _astrology() {
    final details = this.details;
    if (details == null) return null;
    final significance = _map(details['significance']);
    LocalizedText? field(String key, String en, String bo) {
      final map = _map(details[key]);
      return map == null ? null : LocalizedText.fromJson(map[en], map[bo]);
    }

    final astrology = DayAstrology(
      elementCombo: LocalizedText.fromJson(
        significance?['element_combo_en'],
        significance?['element_combo_bo'],
      ),
      comboMeaning: LocalizedText.fromJson(
        significance?['meaning_of_coincidence_en'],
        significance?['meaning_of_coincidence_bo'],
      ),
      verse: LocalizedText.fromJson(
        significance?['day_significance_en'],
        significance?['day_significance_bo'],
      ),
      guidance: [
        for (final card in details['astrology_cards'] as List? ?? const [])
          if (card is Map &&
              card['type'] is String &&
              card['status_en'] is String)
            AstrologyGuidance(
              type: card['type'] as String,
              status: card['status_en'] as String,
              statusBo: card['status_bo'] as String?,
            ),
      ],
      auspiciousTimes: field(
        'auspicious_times',
        'description_en',
        'description_bo',
      ),
      tormaOffering: field('torma_offering', 'direction_en', 'direction_bo'),
      emptyVase: field('empty_vase', 'direction_en', 'direction_bo'),
      avoid: field('daily_restriction', 'description_en', 'description_bo'),
    );
    return astrology.isEmpty ? null : astrology;
  }

  String? _solarTerm() {
    final designation = solar?['designation'];
    if (designation is! String || designation.isEmpty) return null;
    final zodiac = solar?['zodiac'];
    return zodiac is String && zodiac.isNotEmpty
        ? '$designation · $zodiac'
        : designation;
  }

  static Map<String, dynamic>? _map(Object? value) =>
      value is Map ? Map<String, dynamic>.from(value) : null;
}

/// Reads the lunar mansion and element pair out of a `day_summary` such as
/// "10: Thu. mon gru. Wind-Earth; 19 Nov 2026". Some calendars leave the
/// mansion out ("10: Thu. Wind-Earth; …").
({String? mansion, String? combo}) parseDaySummary(String? summary) {
  if (summary == null || summary.isEmpty) return (mansion: null, combo: null);
  final head = summary.split(';').first;
  final parts =
      head.split('. ').map((p) => p.trim()).where((p) => p.isNotEmpty).toList();
  if (parts.length >= 3) return (mansion: parts[1], combo: parts[2]);
  if (parts.length == 2) return (mansion: null, combo: parts[1]);
  return (mansion: null, combo: null);
}

/// Converts the API's hyphenated designation ("Fire-male-Horse") into a
/// space-separated, title-cased label ("Fire Male Horse"). Returns '' for null.
String formatDesignation(String? raw) {
  if (raw == null || raw.trim().isEmpty) return '';
  return raw
      .split('-')
      .map((w) => w.trim())
      .where((w) => w.isNotEmpty)
      .map((w) => w[0].toUpperCase() + w.substring(1).toLowerCase())
      .join(' ');
}
