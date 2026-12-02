// Models for what space admins do around their chant books: the spaces
// they can add books to, and each space's audio library
// (`/cms/author/groups/{id}/assets`).

import 'package:flutter_pecha/features/group_profile/domain/entities/group_member_role.dart';

/// A space from `GET /v2/spaces?view=manage`, with the caller's role in it.
///
/// That list holds every space the caller has a member row in, whatever the
/// role (VIEWER too), so [canCreateContent] decides which ones take books.
class ManagedSpaceModel {
  final String id;
  final String name;
  final String? avatarUrl;

  /// `my_role`: OWNER, ADMIN, AUTHOR or VIEWER; null when not a member
  /// (a super admin's list holds spaces they are not in).
  final String? myRole;

  const ManagedSpaceModel({
    required this.id,
    required this.name,
    this.avatarUrl,
    this.myRole,
  });

  /// The caller may create and edit chant books here.
  bool get canCreateContent => GroupMemberRole.canCreateContent(myRole);

  /// The caller may also change who can see them.
  bool get canChangeVisibility => GroupMemberRole.isAdminTier(myRole);

  factory ManagedSpaceModel.fromJson(Map<String, dynamic> json) {
    return ManagedSpaceModel(
      id: json['id'] as String? ?? '',
      name: _title(json['metadata']),
      avatarUrl: _blankToNull(json['avatar_url']),
      myRole: _blankToNull(json['my_role']),
    );
  }

  /// The space's name is `metadata.title`, in the language asked for.
  static String _title(Object? metadata) {
    if (metadata is Map<String, dynamic>) {
      return (metadata['title'] as String?)?.trim() ?? '';
    }
    if (metadata is List) {
      for (final entry in metadata.whereType<Map<String, dynamic>>()) {
        final title = (entry['title'] as String?)?.trim() ?? '';
        if (title.isNotEmpty) return title;
      }
    }
    return '';
  }
}

/// One page of `GET /v2/spaces?view=manage`.
class ManagedSpacesPageModel {
  final List<ManagedSpaceModel> spaces;
  final int skip;
  final int total;

  const ManagedSpacesPageModel({
    required this.spaces,
    required this.skip,
    required this.total,
  });

  factory ManagedSpacesPageModel.fromJson(Map<String, dynamic> json) {
    // v2 says `spaces`; the v1 route it forwards to says `groups`.
    final rows = (json['spaces'] ?? json['groups']) as List<dynamic>? ?? [];
    final spaces = rows
        .whereType<Map<String, dynamic>>()
        .map(ManagedSpaceModel.fromJson)
        .where((space) => space.id.isNotEmpty)
        .toList(growable: false);
    return ManagedSpacesPageModel(
      spaces: spaces,
      skip: (json['skip'] as num?)?.toInt() ?? 0,
      total: (json['total'] as num?)?.toInt() ?? spaces.length,
    );
  }
}

/// One recording in a space's audio library (`GroupAssetDTO`).
///
/// The library is the space's, not a book's: uploading links it to nothing,
/// and a chant offers it once it is in that chant's `asset_ids`.
class SpaceAudioAssetModel {
  final String id;
  final String spaceId;

  /// The track name; the file name unless someone renamed it.
  final String title;
  final String fileName;

  /// Presigned, so it expires; read it again rather than storing it.
  final String? url;
  final String? mimeType;
  final int? fileSizeBytes;

  /// What the uploader sent; the server does not measure it.
  final int? durationMs;
  final DateTime? createdAt;
  final String? reciterName;
  final String? imageUrl;

  const SpaceAudioAssetModel({
    required this.id,
    required this.spaceId,
    required this.title,
    required this.fileName,
    this.url,
    this.mimeType,
    this.fileSizeBytes,
    this.durationMs,
    this.createdAt,
    this.reciterName,
    this.imageUrl,
  });

  factory SpaceAudioAssetModel.fromJson(Map<String, dynamic> json) {
    final createdAt = json['created_at'];
    return SpaceAudioAssetModel(
      id: json['id'] as String? ?? '',
      spaceId: json['group_id'] as String? ?? '',
      title: (json['title'] as String?)?.trim() ?? '',
      fileName: json['file_name'] as String? ?? '',
      url: _blankToNull(json['asset_url']),
      mimeType: _blankToNull(json['mime_type']),
      fileSizeBytes: (json['file_size_bytes'] as num?)?.toInt(),
      durationMs: (json['duration_ms'] as num?)?.toInt(),
      createdAt: createdAt is String ? DateTime.tryParse(createdAt) : null,
      reciterName: _blankToNull(json['reciter_name']),
      imageUrl: _blankToNull(json['image_url']),
    );
  }
}

/// One page of a space's audio library, newest first.
class SpaceAudioAssetsPageModel {
  final List<SpaceAudioAssetModel> assets;
  final int skip;
  final int limit;
  final int total;

  const SpaceAudioAssetsPageModel({
    required this.assets,
    required this.skip,
    required this.limit,
    required this.total,
  });

  bool get hasMore => skip + assets.length < total;

  factory SpaceAudioAssetsPageModel.fromJson(Map<String, dynamic> json) {
    final rows = json['assets'] as List<dynamic>? ?? const [];
    final assets = rows
        .whereType<Map<String, dynamic>>()
        .map(SpaceAudioAssetModel.fromJson)
        .where((asset) => asset.id.isNotEmpty)
        .toList(growable: false);
    return SpaceAudioAssetsPageModel(
      assets: assets,
      skip: (json['skip'] as num?)?.toInt() ?? 0,
      limit: (json['limit'] as num?)?.toInt() ?? assets.length,
      total: (json['total'] as num?)?.toInt() ?? assets.length,
    );
  }
}

/// A chant that still offers a recording someone tried to delete
/// (`GroupAssetUsageDTO`, from the 409's `usages`).
class SpaceAudioAssetUsageModel {
  final String collectionId;
  final String collectionName;
  final String itemId;
  final String? textTitle;

  const SpaceAudioAssetUsageModel({
    required this.collectionId,
    required this.collectionName,
    required this.itemId,
    this.textTitle,
  });

  factory SpaceAudioAssetUsageModel.fromJson(Map<String, dynamic> json) {
    return SpaceAudioAssetUsageModel(
      collectionId: json['collection_id'] as String? ?? '',
      collectionName: json['collection_name'] as String? ?? '',
      itemId: json['item_id'] as String? ?? '',
      textTitle: _blankToNull(json['text_title']),
    );
  }
}

String? _blankToNull(Object? value) {
  if (value is! String) return null;
  final trimmed = value.trim();
  return trimmed.isEmpty ? null : trimmed;
}
