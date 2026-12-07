import 'package:equatable/equatable.dart';
import 'package:flutter_pecha/features/mala/domain/entities/space_mala.dart';
import 'package:flutter_pecha/features/mala/domain/entities/space_mala_draft.dart';
import 'package:flutter_pecha/shared/domain/value_objects/responsive_image.dart';

/// The API's language code for an app language code: `en` → `EN`,
/// `zh-hans` / `zh_Hans` → `ZH-HANS`.
String mantraLanguageCode(String appCode) =>
    appCode.trim().replaceAll('_', '-').toUpperCase();

/// One language of a mantra (`MantraMetadataDTO` / `MantraMetadataInput`).
class SpaceMantraMetadataModel extends Equatable {
  const SpaceMantraMetadataModel({
    required this.language,
    required this.title,
    required this.mantra,
    this.pronunciation,
  });

  factory SpaceMantraMetadataModel.fromJson(Map<String, dynamic> json) {
    return SpaceMantraMetadataModel(
      language: json['language'] as String? ?? '',
      title: json['title'] as String? ?? '',
      mantra: json['mantra'] as String? ?? '',
      pronunciation: json['pronunciation'] as String?,
    );
  }

  /// The API's code, e.g. `EN` or `ZH-HANS`.
  final String language;
  final String title;
  final String mantra;
  final String? pronunciation;

  Map<String, dynamic> toJson() => {
    'language': language,
    'title': title,
    'mantra': mantra,
    if (pronunciation != null) 'pronunciation': pronunciation,
  };

  @override
  List<Object?> get props => [language, title, mantra, pronunciation];
}

/// A space's mantra (`CMSMantraDTO`), as listed and as returned on create.
class SpaceMantraModel extends Equatable {
  const SpaceMantraModel({
    required this.id,
    this.metadata = const [],
    this.malaImageId,
    this.malaImageUrl,
    this.deityImage,
    this.ownerGroupId,
  });

  factory SpaceMantraModel.fromJson(Map<String, dynamic> json) {
    final metadataJson = json['metadata'];
    final deityJson = json['deity_image'];
    return SpaceMantraModel(
      id: json['id'] as String? ?? '',
      metadata: [
        if (metadataJson is List)
          for (final item in metadataJson)
            if (item is Map<String, dynamic>)
              SpaceMantraMetadataModel.fromJson(item),
      ],
      malaImageId: json['mala_image_id'] as String?,
      malaImageUrl: json['mala_image_url'] as String?,
      deityImage:
          deityJson is Map<String, dynamic>
              ? ResponsiveImage.fromJson(deityJson)
              : null,
      ownerGroupId: json['owner_group_id'] as String?,
    );
  }

  final String id;
  final List<SpaceMantraMetadataModel> metadata;
  final String? malaImageId;

  /// Presigned and expiring.
  final String? malaImageUrl;

  final ResponsiveImage? deityImage;
  final String? ownerGroupId;

  Map<String, dynamic> toJson() => {
    'id': id,
    'metadata': [for (final m in metadata) m.toJson()],
    'mala_image_id': malaImageId,
    'mala_image_url': malaImageUrl,
    'deity_image': deityImage?.toJson(),
    'owner_group_id': ownerGroupId,
  };

  /// The mala in [appLanguage], else English, else its first language.
  /// Null when it has no id or no language to show.
  SpaceMala? toEntity(String appLanguage) {
    if (id.isEmpty || metadata.isEmpty) return null;
    final wanted = mantraLanguageCode(appLanguage);
    SpaceMantraMetadataModel? pick(String code) {
      for (final m in metadata) {
        if (m.language.toUpperCase() == code) return m;
      }
      return null;
    }

    final chosen = pick(wanted) ?? pick('EN') ?? metadata.first;
    final pronunciation = chosen.pronunciation?.trim();
    final url = malaImageUrl;
    final image = deityImage;
    return SpaceMala(
      id: id,
      title: chosen.title,
      text: chosen.mantra,
      pronunciation:
          pronunciation == null || pronunciation.isEmpty ? null : pronunciation,
      beadImageUrl: url == null || url.isEmpty ? null : url,
      deityImage: image == null || image.isEmpty ? null : image,
    );
  }

  @override
  List<Object?> get props => [
    id,
    metadata,
    malaImageId,
    malaImageUrl,
    deityImage,
    ownerGroupId,
  ];
}

/// The `POST /v2/mantras` body for [draft] in the space [spaceId].
///
/// Every language repeats the name as `title` and the script as `mantra`,
/// as platform mantras do; only the pronunciation differs. With no
/// pronunciation typed, one entry in [fallbackLanguage] carries the name and
/// script. Blank pronunciations are left out.
Map<String, dynamic> buildCreateSpaceMantraBody({
  required String spaceId,
  required SpaceMalaDraft draft,
  required String fallbackLanguage,
}) {
  final title = draft.name.trim();
  final mantra = draft.script.trim();
  final metadata = <SpaceMantraMetadataModel>[];
  final seen = <String>{};
  for (final entry in draft.pronunciations.entries) {
    final pronunciation = entry.value.trim();
    if (pronunciation.isEmpty) continue;
    final language = mantraLanguageCode(entry.key);
    if (language.isEmpty || !seen.add(language)) continue;
    metadata.add(
      SpaceMantraMetadataModel(
        language: language,
        title: title,
        mantra: mantra,
        pronunciation: pronunciation,
      ),
    );
  }
  if (metadata.isEmpty) {
    metadata.add(
      SpaceMantraMetadataModel(
        language: mantraLanguageCode(fallbackLanguage),
        title: title,
        mantra: mantra,
      ),
    );
  }
  return {
    'owner_type': 'space',
    'owner_id': spaceId,
    'metadata': [for (final m in metadata) m.toJson()],
    if (draft.malaSkinId != null) 'mala_image_id': draft.malaSkinId,
  };
}
