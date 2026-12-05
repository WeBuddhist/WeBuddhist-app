import 'package:flutter_pecha/features/connect/domain/entities/connect_post_comment.dart';
import 'package:flutter_pecha/features/connect/domain/entities/connect_post_liker.dart';

class ConnectPostLikerModel {
  final String userId;
  final String? firstName;
  final String? lastName;
  final String? displayName;
  final String? avatarUrl;
  final DateTime? createdAt;

  const ConnectPostLikerModel({
    required this.userId,
    this.firstName,
    this.lastName,
    this.displayName,
    this.avatarUrl,
    this.createdAt,
  });

  /// The reply's `user_email` is left out on purpose: a likes list must not
  /// show any part of someone's email.
  factory ConnectPostLikerModel.fromJson(Map<String, dynamic> json) {
    final createdAt = json['created_at'];
    return ConnectPostLikerModel(
      userId: json['user_id'] as String? ?? '',
      firstName: json['first_name'] as String?,
      lastName: json['last_name'] as String?,
      displayName: json['display_name'] as String?,
      avatarUrl: json['avatar_url'] as String?,
      createdAt: createdAt is String ? DateTime.tryParse(createdAt) : null,
    );
  }

  ConnectPostLiker toEntity() {
    return ConnectPostLiker(
      userId: userId,
      user: ConnectPostCommentUser(
        firstName: firstName,
        lastName: lastName,
        userDisplayName: displayName,
        email: '',
        avatarUrl: avatarUrl,
      ),
      createdAt: createdAt,
    );
  }
}

class ConnectPostLikersPageModel {
  final List<ConnectPostLikerModel> likers;
  final int skip;
  final int limit;
  final int total;

  const ConnectPostLikersPageModel({
    required this.likers,
    required this.skip,
    required this.limit,
    required this.total,
  });

  factory ConnectPostLikersPageModel.fromJson(Map<String, dynamic> json) {
    final likesJson = json['likes'] as List<dynamic>? ?? const [];
    final likers =
        likesJson
            .whereType<Map<String, dynamic>>()
            .map(ConnectPostLikerModel.fromJson)
            .toList();

    return ConnectPostLikersPageModel(
      likers: likers,
      skip: (json['skip'] as num?)?.toInt() ?? 0,
      limit: (json['limit'] as num?)?.toInt() ?? likers.length,
      total: (json['total'] as num?)?.toInt() ?? likers.length,
    );
  }

  ConnectPostLikersPage toEntity() {
    return ConnectPostLikersPage(
      likers: likers.map((liker) => liker.toEntity()).toList(),
      skip: skip,
      limit: limit,
      total: total,
    );
  }
}
