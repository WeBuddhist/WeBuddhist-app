import 'package:flutter_pecha/features/calendar/domain/models/moon_phase.dart';
import 'package:flutter_pecha/features/calendar/domain/models/personal_calendar_event.dart';

/// Where a [CalendarEvent] came from. Also the order within one day.
enum CalendarEventKind {
  /// Marked by one of the viewer's calendars, a tradition calendar or a
  /// space's calendar: a practice day, holiday, anniversary, new or full moon.
  calendar,

  /// An event of a space the viewer has joined.
  group,

  /// Added by the viewer to their own calendar.
  personal,
}

/// Days the Tibetan calendars mark themselves, named by the app when the
/// calendar's data doesn't list them.
enum TibetanObservance {
  medicineBuddhaDay,
  guruRinpocheDay,
  fullMoon,
  dakiniDay,
  newMoon,
  losar,

  /// The eve of an Uposatha day (Myanmar calendar).
  uposathaEve,
}

/// A single dated entry shown in the calendar's events list and as a grid
/// marker. [title] is already localized/display-ready.
class CalendarEvent {
  /// Gregorian date (date-only, midnight local) the event falls on.
  final DateTime date;

  /// Tibetan lunar day (1–30) of [date], when known.
  final int? lunarDay;

  /// Display title, e.g. "Full moon" or "Saga Dawa".
  final String title;

  final CalendarEventKind kind;

  /// The moon phase of a new or full moon item.
  final MoonPhase? phase;

  /// For a [CalendarEventKind.calendar] item the app names itself; [title]
  /// is then empty and the name comes from l10n.
  final TibetanObservance? observance;

  /// The tradition calendar of a [CalendarEventKind.calendar] item, e.g.
  /// `phugpa`. Null for a space calendar's item, which has [sourceName].
  final String? calendarType;

  /// Shown on a calendar item's detail sheet. Without one the card doesn't
  /// open.
  final String? description;

  /// A calendar item's name in English, whatever language [title] is in, so
  /// the same day listed by several calendars can be matched.
  final String? englishName;

  /// The personal or space event this entry opens. Null for lunar events.
  final String? eventId;

  /// Who the card credits: the space, or the viewer. Null for lunar events.
  final String? sourceName;
  final String? sourceAvatarUrl;

  final bool allDay;

  /// When this date's session starts; null when all day.
  final DateTime? startsAt;

  /// The whole span of a space event that runs over several days.
  final DateTime? startDate;
  final DateTime? endDate;

  final PersonalRepeat? repeat;
  final int? repeatDay;

  const CalendarEvent({
    required this.date,
    this.lunarDay,
    required this.title,
    required this.kind,
    this.phase,
    this.observance,
    this.calendarType,
    this.description,
    this.englishName,
    this.eventId,
    this.sourceName,
    this.sourceAvatarUrl,
    this.allDay = true,
    this.startsAt,
    this.startDate,
    this.endDate,
    this.repeat,
    this.repeatDay,
  });

  /// Space and personal events open; calendar items only with a description.
  bool get isTappable =>
      eventId != null || (description?.trim().isNotEmpty ?? false);

  bool get isRepeating => repeat != null && repeat != PersonalRepeat.none;

  @override
  String toString() => 'CalendarEvent($date, day $lunarDay, $title, $kind)';
}

/// One page of the calendar feed.
class CalendarFeedPage {
  final List<CalendarEvent> events;

  /// Rows read from the server, including any the app doesn't show.
  final int rowCount;
  final bool hasMore;

  const CalendarFeedPage({
    required this.events,
    required this.rowCount,
    required this.hasMore,
  });
}
