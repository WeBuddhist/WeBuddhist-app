/// A mewa: a number 1–9 and its color, e.g. 2 Black.
class Mewa {
  const Mewa({required this.number, required this.color});

  final int number;
  final String color;
}

/// One of the five energies, rated for the day and for the year.
class AstrologyEnergy {
  const AstrologyEnergy({
    required this.name,
    required this.element,
    required this.todayRating,
    required this.yearRating,
  });

  /// `life_force`, `body`, `power`, `wind_horse`, `soul`.
  final String name;

  /// `wood`, `fire`, `earth`, `iron`, `water`.
  final String element;

  /// `very good`, `good`, `neutral`, `bad`, … as served.
  final String todayRating;
  final String yearRating;
}

/// Personal Tibetan astrology for a birth date on one day
/// (`GET /calendar/about-me`).
class PersonalAstrology {
  const PersonalAstrology({
    required this.birthDate,
    required this.birthElement,
    required this.birthAnimal,
    required this.birthMewa,
    required this.age,
    required this.energies,
    required this.soulDay,
    required this.lifeForceDay,
    required this.obstacleDay,
    required this.laLocation,
    required this.isGuMigYear,
  });

  final DateTime birthDate;
  final String birthElement;
  final String birthAnimal;
  final Mewa? birthMewa;

  /// Tibetan age.
  final int? age;
  final List<AstrologyEnergy> energies;

  /// English weekday names, e.g. "Thursday".
  final String? soulDay;
  final String? lifeForceDay;
  final String? obstacleDay;

  /// Where the la rests today, e.g. "upper arm".
  final String? laLocation;
  final bool isGuMigYear;
}
