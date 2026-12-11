import 'package:flutter_pecha/features/library/data/models/library_json.dart';

/// The edition a transliteration renders; [stale] once that edition's
/// content changed after the transliteration was made.
class LibraryTransliterationSource {
  final String editionId;
  final bool stale;

  const LibraryTransliterationSource({
    required this.editionId,
    this.stale = false,
  });

  static LibraryTransliterationSource? fromJson(Object? json) {
    if (json is! Map<String, dynamic>) return null;
    final editionId = json['edition_id'];
    if (editionId is! String || editionId.isEmpty) return null;
    return LibraryTransliterationSource(
      editionId: editionId,
      stale: json['stale'] as bool? ?? false,
    );
  }
}

/// An edition from `GET /v2/editions/{id}`; [source] feeds the panel metadata.
///
/// A stored transliteration (a publisher's phonetics, a reviewed Chinese
/// transliteration) is an edition of the same text with [type]
/// `transliteration`: [script] is the ISO 15924 code it is written in,
/// [phoneticsFor] who it is written for, and [transliterationOf] the edition
/// it renders, segment by segment through `reference`.
class LibraryEdition {
  static const String transliterationType = 'transliteration';

  final String id;
  final String textId;
  final String? type;
  final String? source;
  final String? script;
  final String? phoneticsFor;
  final LibraryTransliterationSource? transliterationOf;

  /// Ids of the transliteration editions that render this edition.
  final List<String> transliterations;

  const LibraryEdition({
    required this.id,
    required this.textId,
    this.type,
    this.source,
    this.script,
    this.phoneticsFor,
    this.transliterationOf,
    this.transliterations = const [],
  });

  factory LibraryEdition.fromJson(Map<String, dynamic> json) {
    return LibraryEdition(
      id: json['id'] as String,
      textId: json['text_id'] as String? ?? '',
      type: json['type'] as String?,
      source: json['source'] as String?,
      script: json['script'] as String?,
      phoneticsFor: json['phonetics_for'] as String?,
      transliterationOf: LibraryTransliterationSource.fromJson(
        json['transliteration_of'],
      ),
      transliterations: stringListFromJson(json['transliterations']),
    );
  }

  bool get isTransliteration =>
      type == transliterationType || transliterationOf != null;
}
