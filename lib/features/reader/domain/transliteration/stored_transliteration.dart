import 'package:equatable/equatable.dart';

/// A transliteration of a text that the library stores: a publisher's own
/// phonetics, or a reviewed Chinese transliteration. Unlike the scripts a
/// [ScriptConverter] writes on the phone, its wording was chosen by people,
/// so a text that has any is shown through them and never through the
/// converter.
class StoredTransliteration extends Equatable {
  const StoredTransliteration({
    required this.editionId,
    required this.script,
    required this.audience,
    this.source,
    this.stale = false,
  });

  /// From the library's values: [phoneticsFor] is free text there (`english`
  /// as well as `en`), so it is read through [normalizeAudience].
  factory StoredTransliteration.fromLibrary({
    required String editionId,
    String? script,
    String? phoneticsFor,
    String? source,
    bool stale = false,
  }) {
    final trimmedSource = source?.trim();
    return StoredTransliteration(
      editionId: editionId,
      script: (script ?? '').trim(),
      audience: normalizeAudience(phoneticsFor),
      source:
          trimmedSource == null || trimmedSource.isEmpty ? null : trimmedSource,
      stale: stale,
    );
  }

  factory StoredTransliteration.fromJson(Map<String, dynamic> json) {
    return StoredTransliteration(
      editionId: json['edition_id'] as String? ?? '',
      script: json['script'] as String? ?? '',
      audience: json['audience'] as String? ?? '',
      source: json['source'] as String?,
      stale: json['stale'] as bool? ?? false,
    );
  }

  Map<String, dynamic> toJson() => {
    'edition_id': editionId,
    'script': script,
    'audience': audience,
    'source': source,
    'stale': stale,
  };

  /// The library edition that holds the transliteration.
  final String editionId;

  /// ISO 15924 code of the script it is written in: `Latn`, `Hant`, `Cyrl`.
  final String script;

  /// Who it is written for, as a language code where the library's value
  /// names a known language (`en`, `fr`), else that value in lower case.
  /// Empty when the library gives none.
  final String audience;

  /// Where it comes from (a publisher's site); tells apart two
  /// transliterations that share [script] and [audience].
  final String? source;

  /// The original changed after this was made and no editor has confirmed
  /// it since.
  final bool stale;

  /// The pick that names this transliteration in the reader's script
  /// settings. It names the audience, script and source rather than the
  /// edition, so a pick made on one text holds on the next one that offers
  /// the same.
  String get pickId =>
      StoredTransliterationPick(
        audience: audience,
        script: script,
        source: source,
      ).id;

  /// Language code whose font and numerals suit [script].
  String get fontLanguage => switch (script.toLowerCase()) {
    'hant' || 'hans' || 'hani' => 'zh',
    'cyrl' => 'mn',
    'deva' => 'hi',
    'tibt' => 'bo',
    'thai' => 'th',
    'mymr' => 'my',
    'sinh' => 'si',
    _ => 'en',
  };

  /// Whether it is written in Latin letters.
  bool get isLatin => script.toLowerCase() == 'latn';

  @override
  List<Object?> get props => [editionId, script, audience, source, stale];
}

/// A script pick that names a [StoredTransliteration]:
/// `library:<audience>:<script>:<source>`. Every other pick names a script
/// of the on-phone converter.
class StoredTransliterationPick {
  const StoredTransliterationPick({
    required this.audience,
    required this.script,
    this.source,
  });

  static const String prefix = 'library:';

  final String audience;
  final String script;
  final String? source;

  String get id => '$prefix$audience:$script:${source ?? ''}';

  static bool isStored(String? pick) => pick != null && pick.startsWith(prefix);

  /// Null when [pick] is not a stored-transliteration pick.
  static StoredTransliterationPick? parse(String? pick) {
    if (!isStored(pick)) return null;
    // The source is a URL more often than not, so only the first two colons
    // divide the pick.
    final parts = pick!.substring(prefix.length).split(':');
    if (parts.length < 2) return null;
    final source = parts.skip(2).join(':');
    return StoredTransliterationPick(
      audience: parts[0],
      script: parts[1],
      source: source.isEmpty ? null : source,
    );
  }

  bool get isLatin => script.toLowerCase() == 'latn';
}

/// Language names the library has been seen to use in `phonetics_for`, in
/// English and lower case, with the code they stand for.
const Map<String, String> _audienceCodes = {
  'english': 'en',
  'french': 'fr',
  'spanish': 'es',
  'german': 'de',
  'italian': 'it',
  'russian': 'ru',
  'vietnamese': 'vi',
  'chinese': 'zh',
  'portuguese': 'pt',
  'dutch': 'nl',
  'polish': 'pl',
  'japanese': 'ja',
  'korean': 'ko',
  'hindi': 'hi',
  'nepali': 'ne',
  'mongolian': 'mn',
  'thai': 'th',
  'tibetan': 'bo',
  'indonesian': 'id',
};

/// A language tag: a two or three letter code, then perhaps a script or a
/// region (`zh-Hant`, `pt_BR`).
final RegExp _languageTag = RegExp(
  r'^([a-z]{2,3})(?:[-_](?:[a-z]{4}|[a-z]{2}|[0-9]{3}))?$',
);

/// `phonetics_for` as the reader compares it. The library stores the value
/// as given, so both `en` and `english` arrive: a language's English name
/// becomes its code, a tag keeps its language (`zh-Hant` is `zh`), and
/// anything else is kept in lower case.
String normalizeAudience(String? phoneticsFor) {
  final value = (phoneticsFor ?? '').trim().toLowerCase();
  if (value.isEmpty) return '';
  final named = _audienceCodes[value];
  if (named != null) return named;
  return _languageTag.firstMatch(value)?.group(1) ?? value;
}

/// The transliteration of [options] that [pick] shows, or null for the text
/// as written.
///
/// [options] are the transliterations the text on screen has. With none the
/// answer is always null: the on-phone converter is in charge.
///
/// - No pick, or [pickIsAsWritten] (the pick names the script the text is
///   already written in): as written.
/// - A stored pick: the same transliteration, else one for the same
///   audience.
/// - Any other pick asks for a transliteration this text does not have (a
///   converter script, or another text's stored one). The reader then gets
///   the one written for [uiLanguage], else the English one, else the text
///   as written.
StoredTransliteration? resolveStoredTransliteration({
  required List<StoredTransliteration> options,
  required String? pick,
  required String uiLanguage,
  bool pickIsAsWritten = false,
}) {
  if (options.isEmpty || pick == null || pickIsAsWritten) return null;
  final stored = StoredTransliterationPick.parse(pick);
  if (stored != null) {
    for (final option in options) {
      if (option.pickId == pick) return option;
    }
    for (final option in options) {
      if (option.audience == stored.audience &&
          option.script == stored.script) {
        return option;
      }
    }
    for (final option in options) {
      if (option.audience == stored.audience) return option;
    }
  }
  final ui = normalizeAudience(uiLanguage);
  for (final wanted in [ui, 'en']) {
    if (wanted.isEmpty) continue;
    for (final option in options) {
      if (option.audience == wanted) return option;
    }
  }
  return null;
}

/// Whether [option] needs its source in its name: another of [options] is
/// written for the same audience in the same script.
bool storedTransliterationNeedsSource(
  StoredTransliteration option,
  List<StoredTransliteration> options,
) {
  for (final other in options) {
    if (other.editionId != option.editionId &&
        other.audience == option.audience &&
        other.script == option.script) {
      return true;
    }
  }
  return false;
}

/// Whether [option] needs its script in its name: another of [options] is
/// written for the same audience in a different script (Chinese readers given
/// both characters and pinyin).
bool storedTransliterationNeedsScript(
  StoredTransliteration option,
  List<StoredTransliteration> options,
) {
  for (final other in options) {
    if (other.editionId != option.editionId &&
        other.audience == option.audience &&
        other.script != option.script) {
      return true;
    }
  }
  return false;
}

/// A source as a chip can carry it: a link's host without `www.`
/// (`kagyumonlam.org`), any other text as it is.
String storedTransliterationSourceLabel(String source) {
  final uri = Uri.tryParse(source.trim());
  final host = uri?.host ?? '';
  if (host.isEmpty) return source.trim();
  return host.startsWith('www.') ? host.substring(4) : host;
}
