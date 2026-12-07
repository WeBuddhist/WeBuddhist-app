import 'package:flutter_pecha/features/space_create/domain/space_create_draft.dart';

/// One language's text as the space has it.
class SpaceLanguageText {
  const SpaceLanguageText({
    required this.language,
    required this.title,
    this.subTitle,
    this.summary,
    this.description,
  });

  /// App language code, lower case (`en`, `zh-hans`).
  final String language;
  final String title;
  final String? subTitle;

  /// The short `description`, which only Studio edits.
  final String? summary;

  /// `description_long`, the description the app edits.
  final String? description;

  factory SpaceLanguageText.fromJson(Map<String, dynamic> json) {
    return SpaceLanguageText(
      language: (json['language'] as String? ?? '').toLowerCase(),
      title: json['title'] as String? ?? '',
      subTitle: json['sub_title'] as String?,
      summary: json['description'] as String?,
      description: json['description_long'] as String?,
    );
  }
}

/// A website or social link on the space's About.
class SpaceSocialLink {
  const SpaceSocialLink({required this.platform, required this.url});

  final String platform;
  final String url;

  factory SpaceSocialLink.fromJson(Map<String, dynamic> json) {
    return SpaceSocialLink(
      platform: json['platform'] as String? ?? SpaceLinkPlatforms.website,
      url: json['url'] as String? ?? '',
    );
  }

  Map<String, dynamic> toJson() => {'platform': platform, 'url': url.trim()};

  @override
  bool operator ==(Object other) =>
      other is SpaceSocialLink &&
      other.platform == platform &&
      other.url == url;

  @override
  int get hashCode => Object.hash(platform, url);
}

/// Link types, with the values Studio stores (`SOCIAL_PLATFORMS` and its
/// "website" default), so a link reads the same in both.
abstract final class SpaceLinkPlatforms {
  static const website = 'website';
  static const facebook = 'facebook';
  static const instagram = 'instagram';
  static const x = 'x.com';
  static const youtube = 'youtube';
  static const tiktok = 'tiktok';
  static const linkedin = 'linkedin';
  static const email = 'email';

  static const all = [
    website,
    facebook,
    instagram,
    x,
    youtube,
    tiktok,
    linkedin,
    email,
  ];

  /// Studio's `PLATFORM_PATTERNS`: a URL must name its platform's site.
  static final Map<String, RegExp> _patterns = {
    facebook: RegExp(r'facebook\.com', caseSensitive: false),
    x: RegExp(r'(x\.com|twitter\.com)', caseSensitive: false),
    linkedin: RegExp(r'linkedin\.com', caseSensitive: false),
    youtube: RegExp(r'(youtube\.com|youtu\.be)', caseSensitive: false),
    instagram: RegExp(r'instagram\.com', caseSensitive: false),
    tiktok: RegExp(r'tiktok\.com', caseSensitive: false),
  };

  static final _email = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');
  static final _scheme = RegExp(r'^[a-z][a-z0-9+.-]*:', caseSensitive: false);

  /// [url] as it is saved: trimmed, and a web link typed without a scheme
  /// (`www.example.org`, `facebook.com/x`) gets `https://`, since the space
  /// page can't open a link without one. An email stays the bare address.
  static String normalized(String platform, String url) {
    final value = url.trim();
    if (value.isEmpty || platform == email || _scheme.hasMatch(value)) {
      return value;
    }
    return 'https://$value';
  }

  /// Whether [url] fits [platform]: an email address for email, otherwise a
  /// web address, and a social link must be on its own site, as Studio
  /// checks.
  static bool isValid(String platform, String url) {
    final value = url.trim();
    if (value.isEmpty) return false;
    if (platform == email) {
      final address =
          value.toLowerCase().startsWith('mailto:')
              ? value.substring(7)
              : value;
      return _email.hasMatch(address);
    }
    final uri = Uri.tryParse(normalized(platform, value));
    if (uri == null ||
        (uri.scheme != 'http' && uri.scheme != 'https') ||
        !uri.host.contains('.') ||
        value.contains(RegExp(r'\s'))) {
      return false;
    }
    final pattern = _patterns[platform];
    return pattern == null || pattern.hasMatch(value);
  }
}

/// The space as its admins see it (`GET /spaces/{id}?view=manage`), to fill
/// the Edit space form.
class SpaceManageDetail {
  const SpaceManageDetail({
    required this.id,
    required this.isPublic,
    required this.texts,
    this.avatarKey,
    this.avatarUrl,
    this.bannerKey,
    this.bannerUrl,
    this.traditionCode,
    this.socialLinks = const [],
  });

  final String id;
  final bool isPublic;
  final List<SpaceLanguageText> texts;
  final String? avatarKey;
  final String? avatarUrl;
  final String? bannerKey;
  final String? bannerUrl;
  final String? traditionCode;
  final List<SpaceSocialLink> socialLinks;

  factory SpaceManageDetail.fromJson(Map<String, dynamic> json) {
    // One language comes back as an object, several as a list.
    final rawMetadata = json['metadata'];
    final metadata = switch (rawMetadata) {
      final List<dynamic> list => list.whereType<Map<String, dynamic>>(),
      final Map<String, dynamic> one => [one],
      _ => const <Map<String, dynamic>>[],
    };
    final tradition = json['tradition'];
    return SpaceManageDetail(
      id: json['id'] as String,
      isPublic: json['is_public'] as bool? ?? true,
      texts:
          [
            for (final entry in metadata) SpaceLanguageText.fromJson(entry),
          ].where((text) => text.language.isNotEmpty).toList(),
      avatarKey: json['avatar_key'] as String?,
      avatarUrl: json['avatar_url'] as String?,
      bannerKey: json['banner_key'] as String?,
      bannerUrl: json['banner_url'] as String?,
      traditionCode:
          tradition is Map<String, dynamic>
              ? tradition['code'] as String?
              : null,
      socialLinks: [
        for (final link
            in (json['social_links'] as List<dynamic>? ?? const [])
                .whereType<Map<String, dynamic>>())
          SpaceSocialLink.fromJson(link),
      ],
    );
  }
}

/// Body of `PATCH /spaces/{id}` (v2): only what changed is sent, which is
/// how the backend tells a field to keep from one to change.
class UpdateSpaceRequest {
  const UpdateSpaceRequest({
    this.metadata,
    this.isPublic,
    this.avatarKey,
    this.bannerKey,
    this.traditionCode,
  });

  /// Replaces every language's text when sent.
  final List<SpaceMetadataInput>? metadata;
  final bool? isPublic;
  final String? avatarKey;
  final String? bannerKey;

  /// Cannot be cleared: the backend refuses a blank tradition on an edit.
  final String? traditionCode;

  bool get isEmpty =>
      metadata == null &&
      isPublic == null &&
      avatarKey == null &&
      bannerKey == null &&
      traditionCode == null;

  Map<String, dynamic> toJson() => {
    if (metadata != null)
      'metadata': [for (final entry in metadata!) entry.toJson()],
    if (isPublic != null) 'is_public': isPublic,
    if (avatarKey != null) 'avatar_key': avatarKey,
    if (bannerKey != null) 'banner_key': bannerKey,
    if (traditionCode != null) 'tradition_code': traditionCode,
  };
}
