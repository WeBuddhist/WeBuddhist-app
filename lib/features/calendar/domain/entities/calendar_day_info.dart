/// Text the calendar API serves in English, often with a Tibetan version, and
/// a Chinese one from the Chinese calendar.
class LocalizedText {
  const LocalizedText(this.en, [this.bo, this.zh]);

  final String en;
  final String? bo;
  final String? zh;

  /// Tibetan or Chinese when the app shows it and the API sent it, else
  /// English.
  String resolve(String languageCode) {
    final local = switch (languageCode) {
      'bo' => bo,
      'zh' => zh,
      _ => null,
    };
    if (local != null && local.isNotEmpty) return local;
    return en;
  }

  /// Null when there's no English text.
  static LocalizedText? fromJson(Object? en, Object? bo, [Object? zh]) {
    if (en is! String || en.trim().isEmpty) return null;
    return LocalizedText(
      en.trim(),
      bo is String ? bo.trim() : null,
      zh is String ? zh.trim() : null,
    );
  }

  @override
  bool operator ==(Object other) =>
      other is LocalizedText &&
      other.en == en &&
      other.bo == bo &&
      other.zh == zh;

  @override
  int get hashCode => Object.hash(en, bo, zh);
}

/// Something a calendar marks on a day: a practice day ("Guru Rinpoche Day"),
/// a holiday, or an anniversary. [description] is optional.
class CalendarObservance {
  const CalendarObservance({
    required this.name,
    this.description,
    this.isPracticeDay = false,
  });

  final LocalizedText name;
  final LocalizedText? description;

  /// True for the day's practice day (`details.auspicious_day`), false for
  /// events and anniversaries.
  final bool isPracticeDay;
}

/// One "Daily guidance" tag, e.g. naga day → neutral.
class AstrologyGuidance {
  const AstrologyGuidance({
    required this.type,
    required this.status,
    this.statusBo,
  });

  /// `naga_day`, `flag_day`, `fire_ritual`, `hair_cutting`, …
  final String type;

  /// `auspicious`, `extremely_auspicious`, `neutral`, `avoid`, `caution`, …
  final String status;

  /// The API's Tibetan label for [status]; English labels come from l10n.
  final String? statusBo;
}

/// General astrology for one day, from a Tibetan calendar's `details`.
class DayAstrology {
  const DayAstrology({
    this.elementCombo,
    this.comboMeaning,
    this.verse,
    this.guidance = const [],
    this.auspiciousTimes,
    this.tormaOffering,
    this.emptyVase,
    this.avoid,
  });

  /// "Wind-Earth".
  final LocalizedText? elementCombo;
  final LocalizedText? comboMeaning;

  /// The day's verse (`day_significance`).
  final LocalizedText? verse;
  final List<AstrologyGuidance> guidance;
  final LocalizedText? auspiciousTimes;

  /// Directions, e.g. "southeast".
  final LocalizedText? tormaOffering;
  final LocalizedText? emptyVase;
  final LocalizedText? avoid;

  bool get isEmpty =>
      elementCombo == null &&
      verse == null &&
      guidance.isEmpty &&
      auspiciousTimes == null &&
      tormaOffering == null &&
      emptyVase == null &&
      avoid == null;
}
