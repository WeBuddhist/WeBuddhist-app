import 'package:equatable/equatable.dart';
import 'package:flutter_pecha/features/mala/data/models/space_mantra_model.dart';
import 'package:flutter_pecha/features/mala/domain/entities/mala_request.dart';
import 'package:flutter_pecha/features/mala/domain/entities/space_mala_draft.dart';
import 'package:flutter_pecha/shared/domain/value_objects/responsive_image.dart';

/// How a requested mantra sounds in one language
/// (`MalaRequestPronunciation`).
class MalaRequestPronunciationModel extends Equatable {
  const MalaRequestPronunciationModel({
    required this.language,
    required this.text,
  });

  factory MalaRequestPronunciationModel.fromJson(Map<String, dynamic> json) {
    return MalaRequestPronunciationModel(
      language: json['language'] as String? ?? '',
      text: json['text'] as String? ?? '',
    );
  }

  /// The API's code, e.g. `EN` or `ZH-HANS`.
  final String language;
  final String text;

  Map<String, dynamic> toJson() => {'language': language, 'text': text};

  @override
  List<Object?> get props => [language, text];
}

/// One mantra of a request (`MalaRequestMantra`).
class MalaRequestMantraModel extends Equatable {
  const MalaRequestMantraModel({
    required this.originalScript,
    this.pronunciations = const [],
  });

  factory MalaRequestMantraModel.fromJson(Map<String, dynamic> json) {
    final pronunciationsJson = json['pronunciations'];
    return MalaRequestMantraModel(
      originalScript: json['original_script'] as String? ?? '',
      pronunciations: [
        if (pronunciationsJson is List)
          for (final item in pronunciationsJson)
            if (item is Map<String, dynamic>)
              MalaRequestPronunciationModel.fromJson(item),
      ],
    );
  }

  /// The mantra in Tibetan or Sanskrit; the API requires it.
  final String originalScript;
  final List<MalaRequestPronunciationModel> pronunciations;

  Map<String, dynamic> toJson() => {
    'original_script': originalScript,
    'pronunciations': [for (final p in pronunciations) p.toJson()],
  };

  @override
  List<Object?> get props => [originalScript, pronunciations];
}

/// A space's mala request (`MalaRequestDTO`).
class MalaRequestModel extends Equatable {
  const MalaRequestModel({
    required this.id,
    required this.spaceId,
    required this.status,
    required this.name,
    this.mantras = const [],
    this.beadsPerRound = SpaceMalaDraft.defaultBeadsPerRound,
    this.malaImageId,
    this.malaSkinUrl,
    this.backgroundImageKey,
    this.backgroundImage,
    this.notes,
    this.audience,
    this.reply,
    this.mantraId,
    this.submittedAt,
    this.reviewedAt,
  });

  factory MalaRequestModel.fromJson(Map<String, dynamic> json) {
    final mantrasJson = json['mantras'];
    final skinJson = json['mala_skin'];
    final backgroundJson = json['background_image'];
    return MalaRequestModel(
      id: json['id'] as String? ?? '',
      spaceId: json['space_id'] as String? ?? '',
      status: json['status'] as String? ?? '',
      name: json['name'] as String? ?? '',
      mantras: [
        if (mantrasJson is List)
          for (final item in mantrasJson)
            if (item is Map<String, dynamic>)
              MalaRequestMantraModel.fromJson(item),
      ],
      beadsPerRound:
          (json['beads_per_round'] as num?)?.toInt() ??
          SpaceMalaDraft.defaultBeadsPerRound,
      malaImageId: json['mala_image_id'] as String?,
      malaSkinUrl:
          skinJson is Map<String, dynamic> ? skinJson['url'] as String? : null,
      backgroundImageKey: json['background_image_key'] as String?,
      backgroundImage:
          backgroundJson is Map<String, dynamic>
              ? ResponsiveImage.fromJson(backgroundJson)
              : null,
      notes: json['notes'] as String?,
      audience: json['audience'] as String?,
      reply: json['reply'] as String?,
      mantraId: json['mantra_id'] as String?,
      submittedAt: json['submitted_at'] as String?,
      reviewedAt: json['reviewed_at'] as String?,
    );
  }

  final String id;
  final String spaceId;

  /// As sent: `IN_REVIEW`, `CHANGES_REQUESTED`, `APPROVED` or `REJECTED`.
  final String status;
  final String name;
  final List<MalaRequestMantraModel> mantras;
  final int beadsPerRound;
  final String? malaImageId;

  /// `mala_skin.url`: presigned and expiring.
  final String? malaSkinUrl;
  final String? backgroundImageKey;
  final ResponsiveImage? backgroundImage;
  final String? notes;

  /// `SPACE` or `EVERYONE`.
  final String? audience;
  final String? reply;
  final String? mantraId;

  /// ISO 8601, as sent.
  final String? submittedAt;
  final String? reviewedAt;

  Map<String, dynamic> toJson() => {
    'id': id,
    'space_id': spaceId,
    'status': status,
    'name': name,
    'mantras': [for (final m in mantras) m.toJson()],
    'beads_per_round': beadsPerRound,
    'mala_image_id': malaImageId,
    'mala_skin':
        malaSkinUrl == null ? null : {'id': malaImageId, 'url': malaSkinUrl},
    'background_image_key': backgroundImageKey,
    'background_image': backgroundImage?.toJson(),
    'notes': notes,
    'audience': audience,
    'reply': reply,
    'mantra_id': mantraId,
    'submitted_at': submittedAt,
    'reviewed_at': reviewedAt,
  };

  MalaRequest toEntity() {
    String? present(String? value) =>
        value == null || value.trim().isEmpty ? null : value;
    return MalaRequest(
      id: id,
      spaceId: spaceId,
      status: MalaRequestStatus.fromApi(status),
      name: name,
      beadsPerRound: beadsPerRound,
      malaSkinId: present(malaImageId),
      malaSkinUrl: present(malaSkinUrl),
      notes: present(notes),
      reply: present(reply),
      mantraId: present(mantraId),
      submittedAt: DateTime.tryParse(submittedAt ?? ''),
    );
  }

  @override
  List<Object?> get props => [
    id,
    spaceId,
    status,
    name,
    mantras,
    beadsPerRound,
    malaImageId,
    malaSkinUrl,
    backgroundImageKey,
    backgroundImage,
    notes,
    audience,
    reply,
    mantraId,
    submittedAt,
    reviewedAt,
  ];
}

/// The `MalaRequestInput` body for [draft]: one mantra with its script and
/// each typed pronunciation, the beads, the bead skin and notes when set, and
/// [backgroundImageKey] from the image upload. Audience is always `SPACE`:
/// the form has no choice for it.
Map<String, dynamic> buildMalaRequestBody({
  required SpaceMalaDraft draft,
  String? backgroundImageKey,
}) {
  final pronunciations = <MalaRequestPronunciationModel>[];
  final seen = <String>{};
  for (final entry in draft.pronunciations.entries) {
    final text = entry.value.trim();
    if (text.isEmpty) continue;
    final language = mantraLanguageCode(entry.key);
    if (language.isEmpty || !seen.add(language)) continue;
    pronunciations.add(
      MalaRequestPronunciationModel(language: language, text: text),
    );
  }
  final notes = draft.notes.trim();
  return {
    'name': draft.name.trim(),
    'mantras': [
      MalaRequestMantraModel(
        originalScript: draft.script.trim(),
        pronunciations: pronunciations,
      ).toJson(),
    ],
    'beads_per_round': draft.beadsPerRound,
    if (draft.malaSkinId != null) 'mala_image_id': draft.malaSkinId,
    if (backgroundImageKey != null) 'background_image_key': backgroundImageKey,
    if (notes.isNotEmpty) 'notes': notes,
    'audience': 'SPACE',
  };
}
