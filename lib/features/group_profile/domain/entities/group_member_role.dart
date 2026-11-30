/// Group membership roles as sent by the backend (`AuthorGroupMemberRole`):
/// `OWNER`, `ADMIN`, `AUTHOR`, `VIEWER`.
///
/// Both the members list and `GET /users/me/permission/{groupId}` use this
/// enum, so role checks live here instead of being repeated per entity.
abstract final class GroupMemberRole {
  static const String owner = 'OWNER';
  static const String admin = 'ADMIN';
  static const String author = 'AUTHOR';

  /// Upper-cased, trimmed role, or null when missing or blank.
  static String? normalize(String? role) {
    final value = role?.trim().toUpperCase();
    if (value == null || value.isEmpty) return null;
    return value;
  }

  static bool isOwner(String? role) => normalize(role) == owner;

  /// `OWNER` and `ADMIN` both manage the group: they see admin controls and
  /// cannot be removed by another admin.
  static bool isAdminTier(String? role) {
    final value = normalize(role);
    return value == owner || value == admin;
  }

  /// `OWNER`, `ADMIN` and `AUTHOR` may create and edit the space's content,
  /// such as its chant books (the backend's `require_can_create_content`).
  /// Changing who can see that content stays with [isAdminTier].
  static bool canCreateContent(String? role) {
    return isAdminTier(role) || normalize(role) == author;
  }
}
