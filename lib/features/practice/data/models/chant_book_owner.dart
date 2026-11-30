/// Who can see a chant book (`RecitationCollectionStatus`), shared by
/// personal and space books.
enum ChantBookStatus {
  /// Only the space's admins see it.
  draft('DRAFT'),

  /// The space's members (a personal book: only its owner).
  private('PRIVATE'),

  /// Everyone on WeBuddhist; others can import it.
  public('PUBLIC');

  const ChantBookStatus(this.apiValue);
  final String apiValue;

  /// The status the API sent, or null when missing or unknown.
  static ChantBookStatus? tryParse(Object? value) {
    if (value is! String) return null;
    final normalized = value.trim().toUpperCase();
    for (final status in values) {
      if (status.apiValue == normalized) return status;
    }
    return null;
  }
}

/// Who owns a chant book: the signed-in user, or a space.
///
/// v2 `/chant-collections` serves both. Only create, list and import take
/// the owner; every other call finds it from the book's id.
sealed class ChantBookOwner {
  const ChantBookOwner();

  /// The signed-in user's own books.
  static const ChantBookOwner me = UserChantBookOwner();

  /// `owner_type` in v2 bodies and queries.
  String get ownerType;

  /// `owner_id` in v2 queries: `me`, or the space id.
  String get ownerId;
}

final class UserChantBookOwner extends ChantBookOwner {
  const UserChantBookOwner();

  @override
  String get ownerType => 'user';

  @override
  String get ownerId => 'me';

  @override
  bool operator ==(Object other) => other is UserChantBookOwner;

  @override
  int get hashCode => (UserChantBookOwner).hashCode;
}

final class SpaceChantBookOwner extends ChantBookOwner {
  const SpaceChantBookOwner(this.spaceId);

  final String spaceId;

  @override
  String get ownerType => 'space';

  @override
  String get ownerId => spaceId;

  @override
  bool operator ==(Object other) =>
      other is SpaceChantBookOwner && other.spaceId == spaceId;

  @override
  int get hashCode => Object.hash(SpaceChantBookOwner, spaceId);
}
