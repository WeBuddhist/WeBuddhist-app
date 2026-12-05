import 'package:flutter_pecha/core/cache/screen_cache/screen_cache_providers.dart';
import 'package:flutter_pecha/core/cache/screen_cache/screen_cache_notifier.dart';
import 'package:flutter_pecha/core/config/locale/locale_notifier.dart';
import 'package:flutter_pecha/core/di/core_providers.dart';
import 'package:flutter_pecha/features/calendar/data/datasource/calendar_remote_datasource.dart';
import 'package:flutter_pecha/features/calendar/data/kharag_tibetan_calendar_service.dart';
import 'package:flutter_pecha/features/calendar/data/repositories/calendar_repository_impl.dart';
import 'package:flutter_pecha/features/calendar/domain/entities/personal_astrology.dart';
import 'package:flutter_pecha/features/calendar/domain/entities/tibetan_calendar_day.dart';
import 'package:flutter_pecha/features/calendar/domain/models/calendar_event.dart';
import 'package:flutter_pecha/features/calendar/domain/models/calendar_type.dart';
import 'package:flutter_pecha/features/calendar/domain/models/moon_phase.dart';
import 'package:flutter_pecha/features/calendar/domain/repositories/calendar_repository.dart';
import 'package:flutter_pecha/features/calendar/domain/tibetan_calendar_service.dart';
import 'package:flutter_pecha/features/calendar/domain/usecases/get_calendar_month_usecase.dart';
import 'package:flutter_pecha/features/calendar/domain/usecases/get_today_calendar_usecase.dart';
import 'package:flutter_pecha/features/calendar/presentation/providers/calendar_type_providers.dart';
import 'package:flutter_pecha/features/calendar/presentation/providers/calendar_event_sources_providers.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_pecha/core/error/failures.dart';
import 'package:fpdart/fpdart.dart';

// ============ Engine (offline fallback + lunar-month mapping) ============

/// The local Tibetan-calendar engine. Used as the offline fallback and to
/// translate Gregorian dates → the lunar months the backend is keyed by.
final tibetanCalendarServiceProvider = Provider<TibetanCalendarService>(
  (ref) => const KharagTibetanCalendarService(),
);

// ============ Backend data layer ============

final calendarRemoteDatasourceProvider = Provider<CalendarRemoteDatasource>(
  (ref) => CalendarRemoteDatasource(dio: ref.watch(dioProvider)),
);

/// The repository for one tradition calendar.
final calendarRepositoryForTypeProvider =
    Provider.family<CalendarRepository, String>(
      (ref, calendarType) => CalendarRepositoryImpl(
        datasource: ref.watch(calendarRemoteDatasourceProvider),
        store: ref.watch(screenCacheStoreProvider),
        calendarType: calendarType,
      ),
    );

/// The repository of the viewer's main calendar (the grid's). Rebuilt when it
/// changes, so every month, today and the event feed are fetched (and cached)
/// in that calendar.
final calendarRepositoryProvider = Provider<CalendarRepository>(
  (ref) => ref.watch(
    calendarRepositoryForTypeProvider(ref.watch(selectedCalendarTypeProvider)),
  ),
);

final getCalendarMonthUseCaseProvider = Provider<GetCalendarMonthUseCase>(
  (ref) => GetCalendarMonthUseCase(ref.watch(calendarRepositoryProvider)),
);

final getTodayCalendarUseCaseProvider = Provider<GetTodayCalendarUseCase>(
  (ref) => GetTodayCalendarUseCase(ref.watch(calendarRepositoryProvider)),
);

// ============ Selection / navigation state ============

/// Returns [date] with the time component stripped (midnight local).
DateTime dateOnly(DateTime date) => DateTime(date.year, date.month, date.day);

/// Day selected in the grid; drives the date row, top card and items.
/// Defaults to today.
final selectedCalendarDayProvider = StateProvider<DateTime>(
  (ref) => dateOnly(DateTime.now()),
);

/// Month shown in the grid (normalized to the 1st). Defaults to this month.
final focusedCalendarMonthProvider = StateProvider<DateTime>((ref) {
  final now = DateTime.now();
  return DateTime(now.year, now.month, 1);
});

/// Back to the opening view: today selected and its month shown.
void showCalendarToday(WidgetRef ref) {
  final today = dateOnly(DateTime.now());
  ref.read(selectedCalendarDayProvider.notifier).state = today;
  ref.read(focusedCalendarMonthProvider.notifier).state = DateTime(
    today.year,
    today.month,
    1,
  );
}

// ============ Backend months ============

/// One Gregorian month as the backend served it, or the failure that stopped
/// it. [days] is empty on failure so callers fall back to the engine.
class CalendarMonthData {
  const CalendarMonthData(this.days, [this.failure]);

  static const empty = CalendarMonthData([]);

  final List<TibetanCalendarDay> days;
  final Failure? failure;
}

CalendarMonthData _monthData(Either<Failure, List<TibetanCalendarDay>> r) =>
    r.fold((f) => CalendarMonthData(const [], f), CalendarMonthData.new);

/// A Gregorian month of one tradition calendar.
typedef CalendarMonthKey = ({int year, int month, String calendarType});

/// A Gregorian month of one space's calendar.
typedef SpaceMonthKey = ({int year, int month, String spaceId});

/// One authoritative Gregorian month of a tradition calendar: the stored month
/// shows first, the server month replaces it if changed.
final calendarMonthProvider = AsyncNotifierProvider.family<
  ScreenCacheFamilyNotifier<
    List<TibetanCalendarDay>,
    CalendarMonthData,
    CalendarMonthKey
  >,
  CalendarMonthData,
  CalendarMonthKey
>(() {
  return ScreenCacheFamilyNotifier((ref, key, bind) {
    final repository = ref.watch(
      calendarRepositoryForTypeProvider(key.calendarType),
    );
    final source = repository.monthSource(key.year, key.month);
    if (source == null) {
      return bind.stream(
        null,
        repository.watchMonth(key.year, key.month).map(_monthData),
      );
    }
    return bind.source(source, select: _monthData);
  });
});

/// One Gregorian month of a space's calendar.
final spaceCalendarMonthProvider = AsyncNotifierProvider.family<
  ScreenCacheFamilyNotifier<
    List<TibetanCalendarDay>,
    CalendarMonthData,
    SpaceMonthKey
  >,
  CalendarMonthData,
  SpaceMonthKey
>(() {
  return ScreenCacheFamilyNotifier((ref, key, bind) {
    return bind.source(
      spaceCalendarMonthSource(
        datasource: ref.watch(calendarRemoteDatasourceProvider),
        store: ref.watch(screenCacheStoreProvider),
        year: key.year,
        month: key.month,
        spaceId: key.spaceId,
      ),
      select: _monthData,
    );
  });
});

/// The padded Gregorian range the grid renders for [month] — the month plus a
/// week on each side to cover table_calendar's leading/trailing days.
({DateTime start, DateTime end}) _visibleRange(DateTime month) => (
  start: DateTime(month.year, month.month, 1 - 7),
  end: DateTime(month.year, month.month + 1, 7),
);

/// Steps by calendar day, not by 24 hours: across a daylight-saving change a
/// day is 23 or 25 hours long, and adding a `Duration` would drift off
/// midnight (skipping or repeating a day).
Iterable<DateTime> _daysIn(DateTime start, DateTime end) sync* {
  for (
    var d = dateOnly(start);
    !d.isAfter(end);
    d = DateTime(d.year, d.month, d.day + 1)
  ) {
    yield d;
  }
}

/// The calendar day before [date], at midnight. Not `subtract(1 day)`, which
/// lands on 23:00 or 01:00 on the day after a daylight-saving change.
DateTime previousDay(DateTime date) =>
    DateTime(date.year, date.month, date.day - 1);

/// Synchronous engine-computed days for the visible range of [month]. Always
/// available (offline-safe) and rendered instantly; the backend overlay refines
/// it when it arrives.
final engineMonthDaysProvider =
    Provider.family<Map<DateTime, TibetanCalendarDay>, DateTime>((ref, month) {
      final service = ref.watch(tibetanCalendarServiceProvider);
      final range = _visibleRange(month);
      return {
        for (final day in _daysIn(range.start, range.end))
          day: TibetanCalendarDay.fromEngine(day, service),
      };
    });

/// Backend days of [calendarType] over the visible range of [month], keyed by
/// Gregorian date. Empty while nothing has arrived. Watches every Gregorian
/// month the grid spans and rebuilds as each one lands or refreshes.
final calendarTypeDaysProvider = Provider.family<
  Map<DateTime, TibetanCalendarDay>,
  ({DateTime month, String calendarType})
>((ref, arg) {
  final range = _visibleRange(arg.month);
  final keys = {
    for (final d in _daysIn(range.start, range.end))
      (year: d.year, month: d.month, calendarType: arg.calendarType),
  };
  final days = <DateTime, TibetanCalendarDay>{};
  for (final key in keys) {
    final month = ref.watch(calendarMonthProvider(key)).valueOrNull;
    for (final day in month?.days ?? const <TibetanCalendarDay>[]) {
      final g = day.gregorianDate;
      if (g == null) continue; // omitted day — no grid cell
      final k = dateOnly(g);
      if (!k.isBefore(range.start) && !k.isAfter(range.end)) days[k] = day;
    }
  }
  return days;
});

/// Backend days of the main calendar overlaying the visible range of [month].
final backendMonthOverlayProvider =
    Provider.family<Map<DateTime, TibetanCalendarDay>, DateTime>(
      (ref, month) => ref.watch(
        calendarTypeDaysProvider((
          month: month,
          calendarType: ref.watch(selectedCalendarTypeProvider),
        )),
      ),
    );

/// Resolved days for [month]: engine values overlaid with backend values where
/// available. Synchronous (engine is always present); updates when the backend
/// overlay changes. This is what the grid reads.
final resolvedMonthDaysProvider =
    Provider.family<Map<DateTime, TibetanCalendarDay>, DateTime>((ref, month) {
      final overlay = ref.watch(backendMonthOverlayProvider(month));
      // The engine computes the Tibetan (Phugpa) calendar only: another main
      // calendar shows its lunar days once its data is in.
      if (!isVajrayanaCalendar(ref.watch(selectedCalendarTypeProvider))) {
        return overlay;
      }
      final engine = ref.watch(engineMonthDaysProvider(month));
      if (overlay.isEmpty) return engine;
      return {...engine, ...overlay};
    });

/// The lunar day for [date] resolved through [resolvedMonthDaysProvider] of its
/// own month — used by the top card for the selected day.
final resolvedDayProvider = Provider.family<TibetanCalendarDay, DateTime>((
  ref,
  date,
) {
  final month = DateTime(date.year, date.month, 1);
  final days = ref.watch(resolvedMonthDaysProvider(month));
  return days[dateOnly(date)] ??
      TibetanCalendarDay.fromEngine(
        dateOnly(date),
        ref.watch(tibetanCalendarServiceProvider),
      );
});

/// True when [date] repeats the lunar day of the day before (a doubled day,
/// shown as "3ʹ").
final isRepeatedLunarDayProvider = Provider.family<bool, DateTime>((ref, date) {
  final day = ref.watch(resolvedDayProvider(date));
  final previous = ref.watch(resolvedDayProvider(previousDay(date)));
  return isRepeatedLunarDay(previous, day);
});

bool isRepeatedLunarDay(TibetanCalendarDay? previous, TibetanCalendarDay day) =>
    previous != null &&
    previous.lunarDay == day.lunarDay &&
    previous.lunarMonth == day.lunarMonth;

/// Whether the main calendar's month for [month] is still loading with nothing
/// stored yet, and the failure that stopped it, if any.
final mainMonthStatusProvider =
    Provider.family<({bool loading, Failure? failure}), DateTime>((ref, month) {
      final value = ref.watch(
        calendarMonthProvider((
          year: month.year,
          month: month.month,
          calendarType: ref.watch(selectedCalendarTypeProvider),
        )),
      );
      final failed = value.hasError && !value.hasValue;
      return (
        loading: value.isLoading && !value.hasValue && !failed,
        failure:
            value.valueOrNull?.failure ??
            (failed ? const ServerFailure('Calendar') : null),
      );
    });

/// Whether the main calendar's month [month] has its data: false while it
/// loads with nothing stored, and when it failed with nothing stored. Until
/// then the grid shows dates only (no lunar days or dots), and the cards
/// wait: skeletons while loading, nothing once it failed.
final mainMonthReadyProvider = Provider.family<bool, DateTime>((ref, month) {
  final status = ref.watch(mainMonthStatusProvider(month));
  return !status.loading && status.failure == null;
});

/// Today's Tibetan calendar day from `GET /calendar/today`, with a silent
/// engine fallback on failure.
final todayCalendarDayProvider = AsyncNotifierProvider<
  ScreenCacheNotifier<TibetanCalendarDay, TibetanCalendarDay>,
  TibetanCalendarDay
>(() {
  return ScreenCacheNotifier((ref, bind) {
    final repository = ref.watch(calendarRepositoryProvider);
    TibetanCalendarDay orEngine(Either<Failure, TibetanCalendarDay> result) =>
        result.fold(
          (_) => TibetanCalendarDay.fromEngine(
            dateOnly(DateTime.now()),
            ref.read(tibetanCalendarServiceProvider),
          ),
          (day) => day,
        );

    final source = repository.todaySource();
    if (source == null) {
      return bind.stream(null, repository.watchToday().map(orEngine));
    }
    return bind.source(source, select: orEngine);
  });
});

// ============ Astrology ============

/// The lunar day for [date] in the viewer's Tibetan calendar, which the
/// astrology card and page show: the main calendar's day when it is Tibetan,
/// else the first Tibetan calendar added (see [personalCalendarTypeProvider]),
/// so a Chinese or Theravada main calendar never dates Tibetan astrology.
final astrologyLunarDayProvider = Provider.family<TibetanCalendarDay, DateTime>(
  (ref, date) {
    final type = ref.watch(personalCalendarTypeProvider);
    if (type == ref.watch(selectedCalendarTypeProvider)) {
      return ref.watch(resolvedDayProvider(date));
    }
    final day = dateOnly(date);
    final days = ref.watch(
      calendarTypeDaysProvider((
        month: DateTime(day.year, day.month, 1),
        calendarType: type,
      )),
    );
    // Like a Tibetan main calendar: the engine until its data is in.
    return days[day] ??
        TibetanCalendarDay.fromEngine(
          day,
          ref.watch(tibetanCalendarServiceProvider),
        );
  },
);

/// [isRepeatedLunarDayProvider] for [astrologyLunarDayProvider].
final isRepeatedAstrologyLunarDayProvider = Provider.family<bool, DateTime>((
  ref,
  date,
) {
  final day = ref.watch(astrologyLunarDayProvider(date));
  final previous = ref.watch(astrologyLunarDayProvider(previousDay(date)));
  return isRepeatedLunarDay(previous, day);
});

/// The astrology day for [date]: the Nyingma calendar's day (astrology is one
/// per tradition), with general astrology. Null until it loads.
final astrologyDayProvider = Provider.family<TibetanCalendarDay?, DateTime>((
  ref,
  date,
) {
  final day = dateOnly(date);
  final month = ref.watch(
    calendarMonthProvider((
      year: day.year,
      month: day.month,
      calendarType: astrologyCalendarType,
    )),
  );
  for (final d in month.valueOrNull?.days ?? const <TibetanCalendarDay>[]) {
    final g = d.gregorianDate;
    if (g != null && dateOnly(g) == day) return d;
  }
  return null;
});

/// Whether the astrology month for [date] is still loading with nothing
/// stored yet. Once it has loaded, a day [astrologyDayProvider] can't find has
/// no astrology rather than being on its way.
final astrologyLoadingProvider = Provider.family<bool, DateTime>((ref, date) {
  final value = ref.watch(
    calendarMonthProvider((
      year: date.year,
      month: date.month,
      calendarType: astrologyCalendarType,
    )),
  );
  return value.isLoading && !value.hasValue && !value.hasError;
});

/// Personal astrology for the saved birthday on [date]. Null without a
/// birthday.
final personalAstrologyProvider = FutureProvider.autoDispose
    .family<PersonalAstrology?, DateTime>((ref, date) async {
      final birthday = ref.watch(birthdayProvider.select((b) => b.date));
      if (birthday == null) return null;
      return ref
          .watch(calendarRemoteDatasourceProvider)
          .fetchPersonalAstrology(birthDate: birthday, date: dateOnly(date));
    });

// ============ Items (calendars, spaces and personal events, per day) ============

/// Lunar days the Tibetan calendars mark as practice days.
const _practiceDays = <int, TibetanObservance>{
  8: TibetanObservance.medicineBuddhaDay,
  10: TibetanObservance.guruRinpocheDay,
  15: TibetanObservance.fullMoon,
  25: TibetanObservance.dakiniDay,
  30: TibetanObservance.newMoon,
};

/// What a tradition calendar marks on [day]: the observances its data lists,
/// plus, for the Tibetan calendars, the practice day and Losar when the data
/// doesn't list them, and the Uposatha eve the Myanmar calendar marks.
List<CalendarEvent> calendarItemsFor(
  TibetanCalendarDay day, {
  required DateTime date,
  required String calendarType,
  required String language,
}) {
  final items = <CalendarEvent>[];
  final listsPracticeDay = day.observances.any((o) => o.isPracticeDay);
  CalendarEvent item({
    String title = '',
    String? englishName,
    String? description,
    TibetanObservance? observance,
  }) => CalendarEvent(
    date: date,
    lunarDay: day.lunarDay,
    title: title,
    kind: CalendarEventKind.calendar,
    calendarType: calendarType,
    observance: observance,
    phase: switch (observance) {
      TibetanObservance.fullMoon => MoonPhase.fullMoon,
      TibetanObservance.newMoon => MoonPhase.newMoon,
      _ => null,
    },
    description: description,
    englishName: englishName,
  );

  if (isVajrayanaCalendar(calendarType)) {
    final listsLosar = day.observances.any(
      (o) => o.name.en.toLowerCase().contains('losar'),
    );
    if (day.lunarMonth == 1 && day.lunarDay == 1 && !listsLosar) {
      items.add(item(observance: TibetanObservance.losar));
    }
    final practice = _practiceDays[day.lunarDay];
    if (practice != null && !listsPracticeDay) {
      items.add(item(observance: practice));
    }
  }
  if (day.isUposathaEve) {
    items.add(item(observance: TibetanObservance.uposathaEve));
  }
  for (final observance in day.observances) {
    items.add(
      item(
        title: observance.name.resolve(language),
        englishName: observance.name.en,
        description: observance.description?.resolve(language),
      ),
    );
  }
  return items;
}

/// Every item in the Gregorian [month], by date: what each of the viewer's
/// calendars marks (tradition calendars first, then space calendars), then
/// space and personal events from the server's feed.
final monthItemsProvider = Provider.family<
  Map<DateTime, List<CalendarEvent>>,
  DateTime
>((ref, month) {
  final selection = ref.watch(calendarSelectionProvider);
  final primary = selection.primaryType;
  final language = ref.watch(contentLanguageProvider);
  final feed = ref.watch(calendarFeedProvider(month)).valueOrNull ?? const [];
  final viewer = ref.watch(calendarViewerProvider);
  final lastDay = DateTime(month.year, month.month + 1, 0);
  final items = <DateTime, List<CalendarEvent>>{};
  void add(DateTime date, CalendarEvent event) =>
      (items[dateOnly(date)] ??= []).add(event);

  for (final type in selection.calendarTypes) {
    // The main calendar falls back to the engine like the grid; others
    // show once their month arrives.
    final days =
        type == primary
            ? ref.watch(resolvedMonthDaysProvider(month))
            : ref.watch(
              calendarTypeDaysProvider((month: month, calendarType: type)),
            );
    for (var d = 1; d <= lastDay.day; d++) {
      final date = DateTime(month.year, month.month, d);
      final day = days[date];
      if (day == null) continue;
      for (final item in calendarItemsFor(
        day,
        date: date,
        calendarType: type,
        language: language,
      )) {
        add(date, item);
      }
    }
  }

  for (final space in selection.spaces) {
    final data =
        ref
            .watch(
              spaceCalendarMonthProvider((
                year: month.year,
                month: month.month,
                spaceId: space.id,
              )),
            )
            .valueOrNull;
    for (final day in data?.days ?? const <TibetanCalendarDay>[]) {
      final g = day.gregorianDate;
      if (g == null || g.month != month.month || g.year != month.year) {
        continue;
      }
      for (final observance in day.observances) {
        add(
          g,
          CalendarEvent(
            date: dateOnly(g),
            lunarDay: day.lunarDay,
            title: observance.name.resolve(language),
            englishName: observance.name.en,
            kind: CalendarEventKind.calendar,
            sourceName: space.name,
            sourceAvatarUrl: space.avatarUrl,
            description: observance.description?.resolve(language),
          ),
        );
      }
    }
  }

  for (final event in feed) {
    // Personal rows come without a source; credit them to the viewer.
    final needsViewer =
        event.kind == CalendarEventKind.personal && event.sourceName == null;
    add(
      event.date,
      needsViewer
          ? CalendarEvent(
            date: event.date,
            lunarDay: event.lunarDay,
            title: event.title,
            kind: event.kind,
            eventId: event.eventId,
            sourceName: viewer.name,
            sourceAvatarUrl: viewer.avatarUrl,
            allDay: event.allDay,
            startsAt: event.startsAt,
            repeat: event.repeat,
            repeatDay: event.repeatDay,
          )
          : event,
    );
  }

  for (final entry in items.entries) {
    final list = dedupeCalendarItems(entry.value);
    // Stable: calendar items keep their calendar's order.
    _stableSort(list, (a, b) => a.kind.index.compareTo(b.kind.index));
    items[entry.key] = list;
  }
  return items;
});

/// Several calendars often mark the same day ("Guru Rinpoche Day" in Phugpa,
/// Nyingma and a group's calendar): it is listed once. The copy with a
/// description wins, else the first calendar's.
List<CalendarEvent> dedupeCalendarItems(List<CalendarEvent> items) {
  // Matched on English names, never the displayed (maybe Tibetan) title.
  // The app's own names match the data's ("Full moon" / "Full Moon").
  String? keyOf(CalendarEvent e) {
    if (e.kind != CalendarEventKind.calendar) return null;
    return switch (e.observance) {
      TibetanObservance.medicineBuddhaDay => 'medicine buddha day',
      TibetanObservance.guruRinpocheDay => 'guru rinpoche day',
      TibetanObservance.fullMoon => 'full moon',
      TibetanObservance.dakiniDay => 'dakini day',
      TibetanObservance.newMoon => 'new moon',
      TibetanObservance.losar => 'losar',
      TibetanObservance.uposathaEve => 'uposatha eve',
      null => observanceMatchKey(e.englishName ?? e.title),
    };
  }

  final result = <CalendarEvent>[];
  final indexByKey = <String, int>{};
  for (final item in items) {
    final key = keyOf(item);
    final existing = key == null ? null : indexByKey[key];
    if (existing == null) {
      if (key != null) indexByKey[key] = result.length;
      result.add(item);
    } else if (!result[existing].isTappable && item.isTappable) {
      result[existing] = item;
    }
  }
  return result;
}

/// How an observance's English name is matched across calendars: case and
/// spacing ignored, and any Losar name ("Losar - Tibetan New Year") is Losar.
String observanceMatchKey(String englishName) {
  final key = englishName.trim().toLowerCase().replaceAll(RegExp(r'\s+'), ' ');
  return key.contains('losar') ? 'losar' : key;
}

/// Every item in the Gregorian [month], ordered by date then kind.
final monthEventsProvider = Provider.family<List<CalendarEvent>, DateTime>((
  ref,
  month,
) {
  final byDate = ref.watch(monthItemsProvider(month));
  final dates = byDate.keys.toList()..sort();
  return [for (final date in dates) ...byDate[date]!];
});

/// The items listed under [date].
final dayEventsProvider = Provider.family<List<CalendarEvent>, DateTime>((
  ref,
  date,
) {
  final month = DateTime(date.year, date.month, 1);
  return ref.watch(monthItemsProvider(month))[dateOnly(date)] ?? const [];
});

/// Insertion sort, stable, for the few items of one day.
void _stableSort<T>(List<T> list, int Function(T a, T b) compare) {
  for (var i = 1; i < list.length; i++) {
    final value = list[i];
    var j = i - 1;
    while (j >= 0 && compare(list[j], value) > 0) {
      list[j + 1] = list[j];
      j--;
    }
    list[j + 1] = value;
  }
}
