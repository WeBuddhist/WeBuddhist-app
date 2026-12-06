import 'package:flutter_pecha/features/calendar/domain/entities/personal_astrology.dart';

/// Parses `GET /calendar/about-me`.
PersonalAstrology personalAstrologyFromJson(Map<String, dynamic> json) {
  final birth = _map(json['birth']) ?? const {};
  final weekdays = _map(json['weekdays']) ?? const {};
  final guMig = _map(json['gu_mig']) ?? const {};
  return PersonalAstrology(
    birthDate: DateTime.parse(birth['birth_date'] as String),
    birthElement: birth['element'] as String? ?? '',
    birthAnimal: birth['animal'] as String? ?? '',
    birthMewa: _mewa(birth['mewa']),
    age: (json['age'] as num?)?.toInt(),
    energies: [
      for (final row in json['energies'] as List? ?? const [])
        if (row is Map && row['name'] is String)
          AstrologyEnergy(
            name: row['name'] as String,
            element: row['element'] as String? ?? '',
            todayRating: _map(row['today'])?['rating'] as String? ?? '',
            yearRating: _map(row['this_year'])?['rating'] as String? ?? '',
          ),
    ],
    soulDay: weekdays['soul_day'] as String?,
    lifeForceDay: weekdays['life_force_day'] as String?,
    obstacleDay: weekdays['fatal_day'] as String?,
    laLocation: json['la_location'] as String?,
    isGuMigYear: guMig['is_gu_mig_year'] as bool? ?? false,
  );
}

Mewa? _mewa(Object? value) {
  final map = _map(value);
  final number = (map?['number'] as num?)?.toInt();
  final color = map?['color'];
  if (number == null || color is! String) return null;
  return Mewa(number: number, color: color);
}

Map<String, dynamic>? _map(Object? value) =>
    value is Map ? Map<String, dynamic>.from(value) : null;
