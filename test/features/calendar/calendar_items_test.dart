import 'package:flutter_pecha/features/calendar/data/models/calendar_day_model.dart';
import 'package:flutter_pecha/features/calendar/data/models/personal_astrology_model.dart';
import 'package:flutter_pecha/features/calendar/domain/entities/calendar_day_info.dart';
import 'package:flutter_pecha/features/calendar/domain/entities/tibetan_calendar_day.dart';
import 'package:flutter_pecha/features/calendar/domain/models/calendar_event.dart';
import 'package:flutter_pecha/features/calendar/domain/models/calendar_space.dart';
import 'package:flutter_pecha/features/calendar/domain/models/moon_phase.dart';
import 'package:flutter_pecha/features/calendar/presentation/providers/tibetan_calendar_providers.dart';
import 'package:flutter_test/flutter_test.dart';

/// 19 Nov 2026 in Nyingma, trimmed from `GET /calendar/2026/11`.
const _nyingmaDay = {
  'gregorian_date': '2026-11-19',
  'lunar_day': 10,
  'lunar_month': {'month': 10, 'designation': 'Mindruk-Dawa (Ox)'},
  'new_year': {'year': '2153', 'designation': 'Fire-Horse'},
  'day_summary': '10: Thu. Wind-Earth; 19 Nov 2026',
  'events': [
    {
      'name_en': 'Parinirvana of Tulku Pegyal Rinpoche (1931–2001)',
      'name_bo': 'སྤྲུལ་སྐུ།',
      'details_en': null,
    },
  ],
  'details': {
    'significance': {
      'day_significance_en': 'Guru Dorjé Drolö',
      'element_combo_en': 'Wind-Earth',
      'meaning_of_coincidence_en': 'Coincidence of earth and wind elements.',
    },
    'auspicious_day': {
      'name_en': 'Guru Rinpoche Day',
      'short_description_en': 'A sacred day to honor Guru Padmasambhava.',
    },
    'astrology_cards': [
      {'type': 'naga_day', 'status_en': 'neutral', 'status_bo': 'རྒྱུན་ལྡན།'},
      {'type': 'hair_cutting', 'status_en': 'extremely_auspicious'},
    ],
    'torma_offering': {'direction_en': 'southeast'},
    'empty_vase': {'direction_en': 'north'},
    'daily_restriction': {'description_en': 'avoid Important Activities'},
    'auspicious_times': {'description_en': '5:00 AM · 12:00 PM'},
  },
};

/// 19 Nov 2026 in Phugpa: no events or details, but a lunar mansion and a
/// solar term.
const _phugpaDay = {
  'gregorian_date': '2026-11-19',
  'lunar_day': 10,
  'lunar_month': {'month': 10, 'designation': 'Earth-female-Ox'},
  'new_year': {'year': '2153', 'designation': 'Fire-male-Horse'},
  'day_summary': '10: Thu. mon gru. Wind-Earth; 19 Nov 2026',
  'solar': {'designation': 'Fire-Bird', 'zodiac': 'Dou', 'number': '7'},
  'events': null,
};

TibetanCalendarDay _day(int month, int day) => TibetanCalendarDay(
  gregorianDate: DateTime(2026, 2, 1),
  lunarDay: day,
  lunarMonth: month,
);

void main() {
  group('a calendar day from the API', () {
    test('reads observances, astrology and the Tibetan year', () {
      final day = CalendarDayModel.fromJson(_nyingmaDay).toEntity();
      expect(day.tibetanYear, 2153);
      expect(day.observances.map((o) => o.name.en), [
        'Guru Rinpoche Day',
        'Parinirvana of Tulku Pegyal Rinpoche (1931–2001)',
      ]);
      expect(day.observances.first.isPracticeDay, isTrue);
      expect(
        day.observances.first.description?.en,
        'A sacred day to honor Guru Padmasambhava.',
      );
      expect(day.observances.last.description, isNull);
      expect(day.observances.last.name.resolve('bo'), 'སྤྲུལ་སྐུ།');

      final astrology = day.astrology!;
      expect(astrology.elementCombo?.en, 'Wind-Earth');
      expect(astrology.verse?.en, 'Guru Dorjé Drolö');
      expect(astrology.guidance.map((g) => (g.type, g.status)), [
        ('naga_day', 'neutral'),
        ('hair_cutting', 'extremely_auspicious'),
      ]);
      expect(astrology.tormaOffering?.en, 'southeast');
      expect(astrology.avoid?.en, 'avoid Important Activities');
      expect(day.lunarMansion, isNull);
      expect(day.elementCombo, 'Wind-Earth');
    });

    test('reads the lunar mansion and solar term', () {
      final day = CalendarDayModel.fromJson(_phugpaDay).toEntity();
      expect(day.observances, isEmpty);
      expect(day.astrology, isNull);
      expect(day.lunarMansion, 'mon gru');
      expect(day.elementCombo, 'Wind-Earth');
      expect(day.solarTerm, 'Fire-Bird · Dou');
      expect(day.monthDesignation, 'Earth Female Ox');
    });
  });

  group('calendar items', () {
    final date = DateTime(2026, 2, 1);

    List<CalendarEvent> items(
      TibetanCalendarDay day, [
      String type = 'phugpa',
    ]) => calendarItemsFor(day, date: date, calendarType: type, language: 'en');

    test('Tibetan calendars mark days 8, 10, 15, 25 and 30', () {
      final marked = {
        for (var d = 1; d <= 30; d++)
          if (items(_day(5, d)).singleOrNull?.observance case final o?) d: o,
      };
      expect(marked, {
        8: TibetanObservance.medicineBuddhaDay,
        10: TibetanObservance.guruRinpocheDay,
        15: TibetanObservance.fullMoon,
        25: TibetanObservance.dakiniDay,
        30: TibetanObservance.newMoon,
      });
      expect(items(_day(5, 15)).single.phase, MoonPhase.fullMoon);
      expect(items(_day(5, 15)).single.calendarType, 'phugpa');
      expect(items(_day(5, 15)).single.isTappable, isFalse);
    });

    test('the first day of the first month is Losar', () {
      expect(items(_day(1, 1)).map((e) => e.observance), [
        TibetanObservance.losar,
      ]);
      expect(items(_day(2, 1)), isEmpty);
    });

    test('the data\'s own practice day replaces the app\'s', () {
      final day = CalendarDayModel.fromJson(_nyingmaDay).toEntity();
      final list = items(day, 'nyingmapa');
      expect(list.map((e) => e.observance), [null, null]);
      expect(list.map((e) => e.title), [
        'Guru Rinpoche Day',
        'Parinirvana of Tulku Pegyal Rinpoche (1931–2001)',
      ]);
      expect(list.first.isTappable, isTrue);
      expect(list.last.isTappable, isFalse);
    });

    test('other calendars only list what their data lists', () {
      expect(items(_day(5, 15), 'mahanikaya'), isEmpty);
    });

    test('Myanmar marks the Uposatha eve; the day itself is data', () {
      // 8 and 9 Dec 2026, trimmed from `GET /calendar/2026/12?calendar_type=myanmar`.
      final eve =
          CalendarDayModel.fromJson({
            'gregorian_date': '2026-12-08',
            'lunar_day': 29,
            'lunar_month': {'month': 8, 'designation': 'Tazaungmon'},
            'new_year': null,
            'uposatha': {'type': 'eve'},
            'events': null,
            'details': null,
          }).toEntity();
      final uposatha =
          CalendarDayModel.fromJson({
            'gregorian_date': '2026-12-09',
            'lunar_day': 30,
            'lunar_month': {'month': 8, 'designation': 'Tazaungmon'},
            'uposatha': {'type': 'new'},
            'events': [
              {'name_en': 'New Moon Uposatha', 'name_bo': null},
            ],
          }).toEntity();
      expect(items(eve, 'myanmar').map((e) => e.observance), [
        TibetanObservance.uposathaEve,
      ]);
      expect(items(uposatha, 'myanmar').map((e) => e.title), [
        'New Moon Uposatha',
      ]);
    });

    test('Chinese calendar names show in Chinese', () {
      final day =
          CalendarDayModel.fromJson({
            'gregorian_date': '2026-12-01',
            'lunar_day': 23,
            'lunar_month': {'month': 10, 'designation': '十月'},
            'events': [
              {
                'name_en': 'Ten Fasting Days',
                'name_bo': null,
                'name_zh': '十斋日',
              },
            ],
          }).toEntity();
      List<String> titles(String language) => [
        for (final e in calendarItemsFor(
          day,
          date: date,
          calendarType: 'chinese',
          language: language,
        ))
          e.title,
      ];
      expect(titles('zh'), ['十斋日']);
      expect(titles('en'), ['Ten Fasting Days']);
      expect(titles('bo'), ['Ten Fasting Days']);
    });

    test('in Tibetan, a day several calendars mark is still listed once', () {
      List<CalendarEvent> tibetan(TibetanCalendarDay day, String type) =>
          calendarItemsFor(day, date: date, calendarType: type, language: 'bo');
      final nyingmaJson = {
        ..._nyingmaDay,
        'details': {
          ...(_nyingmaDay['details']! as Map<String, Object?>),
          'auspicious_day': {
            'name_en': 'Guru Rinpoche Day',
            'name_bo': 'གུ་རུ་རིན་པོ་ཆེའི་ཉིན་མོ།',
            'short_description_en': 'A sacred day.',
          },
        },
        'events': [
          {'name_en': 'Losar - Tibetan New Year', 'name_bo': 'ལོ་གསར།'},
        ],
      };
      final nyingma = tibetan(
        CalendarDayModel.fromJson(nyingmaJson).toEntity(),
        'nyingmapa',
      );
      // Phugpa's own Guru Rinpoche Day, and Losar on the same date.
      final phugpa = [
        ...tibetan(_day(10, 10), 'phugpa'),
        ...tibetan(_day(1, 1), 'phugpa'),
      ];
      final list = dedupeCalendarItems([...phugpa, ...nyingma]);
      expect(list.map((e) => e.title), ['གུ་རུ་རིན་པོ་ཆེའི་ཉིན་མོ།', '']);
      // The copy with a description is kept, shown in Tibetan.
      expect(list.first.calendarType, 'nyingmapa');
      expect(list.first.isTappable, isTrue);
      expect(list.last.observance, TibetanObservance.losar);
    });

    test('a day several calendars mark is listed once', () {
      final phugpa = items(_day(10, 10)).single;
      final nyingma = items(
        CalendarDayModel.fromJson(_nyingmaDay).toEntity(),
        'nyingmapa',
      );
      final group = CalendarEvent(
        date: date,
        title: 'Guru Rinpoche Day',
        kind: CalendarEventKind.calendar,
        sourceName: 'Dzongsar Shedra',
      );
      final list = dedupeCalendarItems([phugpa, ...nyingma, group]);
      expect(list.map((e) => e.title), [
        'Guru Rinpoche Day',
        'Parinirvana of Tulku Pegyal Rinpoche (1931–2001)',
      ]);
      // Nyingma's copy has a description, so it is the one listed.
      expect(list.first.calendarType, 'nyingmapa');
      expect(list.first.isTappable, isTrue);
    });

    test('a repeated lunar day', () {
      final first = _day(11, 3);
      expect(isRepeatedLunarDay(first, _day(11, 3)), isTrue);
      expect(isRepeatedLunarDay(first, _day(11, 4)), isFalse);
      expect(isRepeatedLunarDay(null, first), isFalse);
    });
  });

  test('personal astrology from the API', () {
    final astrology = personalAstrologyFromJson({
      'birth': {
        'birth_date': '1998-03-14',
        'element': 'earth',
        'animal': 'tiger',
        'mewa': {'number': 2, 'color': 'black'},
      },
      'age': 29,
      'energies': [
        {
          'name': 'life_force',
          'element': 'wood',
          'today': {'relation': 'son', 'rating': 'good'},
          'this_year': {'relation': 'son', 'rating': 'very good'},
        },
      ],
      'weekdays': {
        'soul_day': 'Thursday',
        'life_force_day': 'Saturday',
        'fatal_day': 'Friday',
      },
      'la_location': 'upper arm',
      'gu_mig': {'is_gu_mig_year': true, 'reasons': []},
    });
    expect(astrology.birthDate, DateTime(1998, 3, 14));
    expect(astrology.birthMewa?.number, 2);
    expect(astrology.age, 29);
    expect(astrology.energies.single.yearRating, 'very good');
    expect(astrology.obstacleDay, 'Friday');
    expect(astrology.isGuMigYear, isTrue);
  });

  test('a calendar space takes the title in the content language', () {
    final space = CalendarSpace.fromSpacesRow({
      'id': 's1',
      'slug': 'dzongsar-shedra',
      'avatar_url': 'https://example.com/a.png',
      'metadata': [
        {'title': 'རྫོང་གསར།', 'language': 'bo'},
        {'title': 'Dzongsar Shedra', 'language': 'en'},
      ],
    }, 'en');
    expect(space?.name, 'Dzongsar Shedra');
    expect(CalendarSpace.fromJson(space!.toJson()), space);
    expect(const LocalizedText('a').resolve('bo'), 'a');
  });
}
