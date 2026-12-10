import 'package:flutter_pecha/features/auth/domain/entities/user.dart';
import 'package:flutter_pecha/features/connect/domain/entities/connect_post_comment.dart';

/// Whether [comment] is [viewer]'s, as far as the app can tell: the comments
/// API names no author id, so this goes by what it does send.
///
/// By email when the viewer has one. A viewer without one (signed in by
/// phone) is matched by name against comments that have no email either:
/// first and last name both equal, a missing last name counting as empty.
/// Two such users with one name both see delete on each other's comments;
/// the server checks the real author and refuses the wrong one (403).
bool isReelCommentMine(ConnectPostComment comment, User? viewer) {
  if (viewer == null) return false;
  final commentEmail = comment.user.email.trim().toLowerCase();
  final viewerEmail = viewer.email?.trim().toLowerCase() ?? '';
  if (viewerEmail.isNotEmpty) return commentEmail == viewerEmail;
  if (commentEmail.isNotEmpty) return false;
  return (comment.user.firstName?.trim() ?? '') ==
          (viewer.firstName?.trim() ?? '') &&
      (comment.user.lastName?.trim() ?? '') == (viewer.lastName?.trim() ?? '');
}

/// The commenter's name, or [fallback] when they have none. Never any part
/// of their email: the comments API returns it, even to signed-out readers,
/// but it is not the app's to show.
String reelCommentAuthorName(
  ConnectPostCommentUser user, {
  required String fallback,
}) {
  final named = [
    user.userDisplayName,
    user.firstName,
    user.lastName,
  ].any((part) => part != null && part.trim().isNotEmpty);
  return named ? user.displayName : fallback;
}
