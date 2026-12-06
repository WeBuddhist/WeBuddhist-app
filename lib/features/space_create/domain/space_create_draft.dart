import 'dart:io';

/// A logo or banner picked on the create form: a photo from the device or
/// one of the bundled ready-made images.
sealed class SpaceImage {
  const SpaceImage();
}

class SpaceImageFile extends SpaceImage {
  const SpaceImageFile(this.file);

  final File file;
}

class SpaceImagePreset extends SpaceImage {
  const SpaceImagePreset(this.preset);

  final SpacePresetImage preset;
}

/// The image a space already has, on the Edit space form. Kept as it is
/// unless the admin picks another, so nothing is uploaded again.
class SpaceImageRemote extends SpaceImage {
  const SpaceImageRemote({required this.key, this.url});

  /// The stored upload key, sent back unchanged.
  final String key;

  /// Where to show it from; null when the backend sent no URL.
  final String? url;
}

/// A ready-made image shipped with the app, as in Studio's preset pickers.
class SpacePresetImage {
  const SpacePresetImage({required this.id, required this.assetPath});

  /// Stable name, also the uploaded file's name.
  final String id;
  final String assetPath;
}

/// The ready-made logos and banners, in the design's order.
abstract final class SpacePresetImages {
  static const _dir = 'assets/images/space_presets';

  static const logos = [
    SpacePresetImage(id: 'logo_lotus', assetPath: '$_dir/logo_lotus.png'),
    SpacePresetImage(
      id: 'logo_dharma_wheel',
      assetPath: '$_dir/logo_dharma_wheel.png',
    ),
    SpacePresetImage(id: 'logo_stupa', assetPath: '$_dir/logo_stupa.png'),
    SpacePresetImage(
      id: 'logo_bodhi_leaf',
      assetPath: '$_dir/logo_bodhi_leaf.png',
    ),
    SpacePresetImage(id: 'logo_sunrise', assetPath: '$_dir/logo_sunrise.png'),
  ];

  static const banners = [
    SpacePresetImage(id: 'banner_sunset', assetPath: '$_dir/banner_sunset.png'),
    SpacePresetImage(id: 'banner_rose', assetPath: '$_dir/banner_rose.png'),
  ];
}

/// One language's title and description.
class SpaceMetadataInput {
  const SpaceMetadataInput({
    required this.language,
    required this.title,
    this.description,
    this.subTitle,
    this.summary,
  });

  /// App language code (`en`, `bo`, `zh-hans`); sent uppercase.
  final String language;
  final String title;

  /// The long description (`description_long`), the one the form edits.
  final String? description;

  /// Studio-only fields the app does not edit. An edit replaces every
  /// language's text, so they are sent back as read, or they would be lost.
  final String? subTitle;
  final String? summary;

  Map<String, dynamic> toJson() => {
    'language': language.toUpperCase(),
    'title': title,
    if (subTitle != null && subTitle!.isNotEmpty) 'sub_title': subTitle,
    if (summary != null && summary!.isNotEmpty) 'description': summary,
    // The space page shows `description_long` first, as Studio writes it.
    if (description != null && description!.isNotEmpty)
      'description_long': description,
  };
}

/// Body of `POST /spaces` (v2).
class CreateSpaceRequest {
  const CreateSpaceRequest({
    required this.metadata,
    required this.isPublic,
    required this.avatarKey,
    this.bannerKey,
    required this.traditionCode,
  });

  final List<SpaceMetadataInput> metadata;
  final bool isPublic;
  final String avatarKey;
  final String? bannerKey;

  /// Always sent: left out, the backend files the space under Vajrayana
  /// (`tibetan`), and an edit can't clear it afterwards.
  final String traditionCode;

  /// The v2 body (`space_type`, which v2 hands to v1 as `group_type`).
  /// COMMUNITY, not the backend's default PAGE: the joined list (Your
  /// spaces), chat, events and accumulators only take COMMUNITY spaces, and
  /// the type cannot be changed after creation.
  Map<String, dynamic> toJson() => {
    'space_type': 'COMMUNITY',
    'is_public': isPublic,
    'avatar_key': avatarKey,
    if (bannerKey != null) 'banner_key': bannerKey,
    'tradition_code': traditionCode,
    'metadata': [for (final entry in metadata) entry.toJson()],
  };
}
