/// One language's title and About text on a space accumulator.
class SpaceAccumulatorText {
  const SpaceAccumulatorText({
    required this.language,
    required this.title,
    required this.description,
  });

  /// App language code, lower case (`en`, `zh-hans`).
  final String language;
  final String title;
  final String description;

  factory SpaceAccumulatorText.fromJson(Map<String, dynamic> json) {
    return SpaceAccumulatorText(
      language: (json['language'] as String? ?? '').toLowerCase(),
      title: json['title'] as String? ?? '',
      description: json['description'] as String? ?? '',
    );
  }

  /// The backend's language codes are upper case (`EN`, `ZH-HANS`).
  Map<String, dynamic> toJson() => {
    'language': language.toUpperCase(),
    'title': title,
    'description': description,
  };

  @override
  bool operator ==(Object other) =>
      other is SpaceAccumulatorText &&
      other.language == language &&
      other.title == title &&
      other.description == description;

  @override
  int get hashCode => Object.hash(language, title, description);
}

/// A video or other link on the accumulator. The backend works out whether
/// it is a YouTube video from the URL.
class SpaceAccumulatorLink {
  const SpaceAccumulatorLink({required this.url, this.title});

  final String url;
  final String? title;

  factory SpaceAccumulatorLink.fromJson(Map<String, dynamic> json) {
    return SpaceAccumulatorLink(
      url: json['url'] as String? ?? '',
      title: json['title'] as String?,
    );
  }

  Map<String, dynamic> toJson() => {
    'url': url.trim(),
    if (title != null && title!.trim().isNotEmpty) 'title': title!.trim(),
  };

  /// Needs a web address, as the backend stores it as one.
  static bool isValid(String url) {
    final uri = Uri.tryParse(url.trim());
    return uri != null &&
        (uri.scheme == 'http' || uri.scheme == 'https') &&
        uri.host.isNotEmpty;
  }

  @override
  bool operator ==(Object other) =>
      other is SpaceAccumulatorLink &&
      other.url.trim() == url.trim() &&
      (other.title ?? '') == (title ?? '');

  @override
  int get hashCode => Object.hash(url.trim(), title ?? '');
}

/// A space accumulator as its admins read it (`GET /accumulations/{id}`
/// with `view=manage`), to fill the edit form. [mantraId] and
/// [malaSkinId] are the ones chosen on the accumulator itself, without the
/// preset's, which is what the form edits.
class SpaceAccumulatorDetail {
  const SpaceAccumulatorDetail({
    required this.id,
    required this.texts,
    this.imageKey,
    this.imageUrl,
    this.targetCount,
    this.startDate,
    this.endDate,
    this.presetId,
    this.mantraId,
    this.malaSkinId,
    this.links = const [],
  });

  final String id;
  final List<SpaceAccumulatorText> texts;
  final String? imageKey;
  final String? imageUrl;
  final int? targetCount;
  final DateTime? startDate;
  final DateTime? endDate;
  final String? presetId;
  final String? mantraId;
  final String? malaSkinId;
  final List<SpaceAccumulatorLink> links;

  factory SpaceAccumulatorDetail.fromJson(Map<String, dynamic> json) {
    final image = json['image'];
    String? imageUrl;
    if (image is Map<String, dynamic>) {
      imageUrl =
          (image['medium'] ?? image['original'] ?? image['thumbnail'])
              as String?;
    }
    var texts =
        [
          for (final entry
              in (json['metadata'] as List<dynamic>? ?? const [])
                  .whereType<Map<String, dynamic>>())
            SpaceAccumulatorText.fromJson(entry),
        ].where((text) => text.language.isNotEmpty).toList();
    // Accumulators made before titles were translated keep their title on
    // the accumulator itself, with no metadata rows. Show it as English, as
    // the backend's own fallback does, so the form doesn't open blank.
    final title = (json['title'] as String?)?.trim() ?? '';
    if (texts.isEmpty && title.isNotEmpty) {
      texts = [
        SpaceAccumulatorText(
          language: 'en',
          title: title,
          description: (json['description'] as String?)?.trim() ?? '',
        ),
      ];
    }
    return SpaceAccumulatorDetail(
      id: json['id'] as String,
      texts: texts,
      imageKey: json['image_key'] as String?,
      imageUrl: imageUrl,
      targetCount: (json['target_count'] as num?)?.toInt(),
      startDate: _date(json['start_date']),
      endDate: _date(json['end_date']),
      presetId: json['preset_accumulator_id'] as String?,
      mantraId: json['own_mantra_id'] as String?,
      malaSkinId: json['own_mala_image_id'] as String?,
      links: [
        for (final link
            in (json['links'] as List<dynamic>? ?? const [])
                .whereType<Map<String, dynamic>>())
          SpaceAccumulatorLink.fromJson(link),
      ],
    );
  }

  /// The calendar day the backend stored, whatever time zone it sent.
  static DateTime? _date(Object? raw) {
    if (raw is! String) return null;
    final parsed = DateTime.tryParse(raw);
    if (parsed == null) return null;
    return DateTime(parsed.year, parsed.month, parsed.day);
  }
}

/// The body of `POST /accumulations` for a space, or of its
/// `PATCH /accumulations/{id}`.
///
/// On an edit the backend keeps a target count or date it is not sent and
/// ignores a null one, so those cannot be cleared. The preset, mantra and
/// bead are the exception: null takes a chosen one off, which is why the
/// edit body always sends them.
class SpaceAccumulatorRequest {
  const SpaceAccumulatorRequest({
    required this.texts,
    this.imageKey,
    this.targetCount,
    this.startDate,
    this.endDate,
    this.presetId,
    this.mantraId,
    this.malaSkinId,
    this.links = const [],
  });

  final List<SpaceAccumulatorText> texts;

  /// The cover's key from `POST /media/uploads`; null keeps the stored one
  /// on an edit.
  final String? imageKey;
  final int? targetCount;
  final DateTime? startDate;
  final DateTime? endDate;
  final String? presetId;
  final String? mantraId;

  /// A bead skin from `GET /mala-skins`. v1 calls it `mala_image_id`, and
  /// this route forwards the body to v1 as it is.
  final String? malaSkinId;
  final List<SpaceAccumulatorLink> links;

  Map<String, dynamic> _fields() => {
    'metadata': [for (final text in texts) text.toJson()],
    if (imageKey != null) 'image_key': imageKey,
    if (targetCount != null) 'target_count': targetCount,
    if (startDate != null) 'start_date': _startOfDay(startDate!),
    if (endDate != null) 'end_date': _endOfDay(endDate!),
    'links': [for (final link in links) link.toJson()],
  };

  /// The space's new accumulator. Nothing chosen is left out.
  Map<String, dynamic> toCreateJson(String spaceId) => {
    'owner_type': 'space',
    'owner_id': spaceId,
    ..._fields(),
    if (presetId != null) 'accumulator_id': presetId,
    if (mantraId != null) 'mantra_id': mantraId,
    if (malaSkinId != null) 'mala_image_id': malaSkinId,
  };

  /// An edit: the preset, mantra and bead go out even when null, so taking
  /// one off clears it.
  Map<String, dynamic> toUpdateJson() => {
    ..._fields(),
    'accumulator_id': presetId,
    'mantra_id': mantraId,
    'mala_image_id': malaSkinId,
  };

  /// Midnight UTC of the picked day, so the day reads the same everywhere.
  static String _startOfDay(DateTime date) =>
      DateTime.utc(date.year, date.month, date.day).toIso8601String();

  /// The last moment of the picked day (UTC), so the accumulator stays open
  /// through its end day. The app treats `end_date` as the instant it ends
  /// (`isPastEndDate`), so midnight would end it a day early. It still
  /// reads back as the same day.
  static String _endOfDay(DateTime date) =>
      DateTime.utc(
        date.year,
        date.month,
        date.day,
        23,
        59,
        59,
      ).toIso8601String();
}

/// A mantra the accumulator can use: the shared library's, or one the
/// space added in Studio.
class SpaceMantraOption {
  const SpaceMantraOption({
    required this.id,
    required this.titles,
    required this.isSpaceOwned,
  });

  final String id;

  /// language (lower case) → title, falling back to the mantra text.
  final Map<String, String> titles;

  /// A space's own mantra cannot go with a linked preset.
  final bool isSpaceOwned;

  factory SpaceMantraOption.fromJson(Map<String, dynamic> json) {
    final titles = <String, String>{};
    for (final entry
        in (json['metadata'] as List<dynamic>? ?? const [])
            .whereType<Map<String, dynamic>>()) {
      final language = (entry['language'] as String? ?? '').toLowerCase();
      final title = (entry['title'] as String?)?.trim();
      final text = (entry['mantra'] as String?)?.trim() ?? '';
      final label = title != null && title.isNotEmpty ? title : text;
      if (language.isNotEmpty && label.isNotEmpty) titles[language] = label;
    }
    // v2 renames v1's `owner_group_id`.
    final owner = json['owner_space_id'] ?? json['owner_group_id'];
    return SpaceMantraOption(
      id: json['id'] as String,
      titles: titles,
      isSpaceOwned: owner is String && owner.isNotEmpty,
    );
  }

  /// The title in [language], else English, else any.
  String titleFor(String language) =>
      titles[language.toLowerCase()] ??
      titles['en'] ??
      (titles.isEmpty ? '' : titles.values.first);
}
