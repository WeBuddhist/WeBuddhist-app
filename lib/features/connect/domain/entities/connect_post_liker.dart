import 'package:flutter_pecha/features/connect/domain/entities/connect_post_comment.dart';

class ConnectPostLiker {
  final String userId;
  final ConnectPostCommentUser user;
  final DateTime? createdAt;

  const ConnectPostLiker({
    required this.userId,
    required this.user,
    this.createdAt,
  });
}

class ConnectPostLikersPage {
  final List<ConnectPostLiker> likers;
  final int skip;
  final int limit;
  final int total;

  const ConnectPostLikersPage({
    required this.likers,
    required this.skip,
    required this.limit,
    required this.total,
  });

  bool get hasMore => skip + likers.length < total;
}
