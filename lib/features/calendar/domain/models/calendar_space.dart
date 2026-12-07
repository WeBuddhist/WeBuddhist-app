/// A space (group) the viewer joined that publishes its own calendar, from
/// `GET /users/me/calendar/spaces`. Its month comes from
/// `GET /calendar/{year}/{month}?space_id=`.
class CalendarSpace {
  const CalendarSpace({required this.id, required this.name, this.avatarUrl});

  final String id;
  final String name;
  final String? avatarUrl;

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    if (avatarUrl != null) 'avatar_url': avatarUrl,
  };

  static CalendarSpace? fromJson(Object? json) {
    if (json is! Map) return null;
    final id = json['id'];
    final name = json['name'];
    if (id is! String || id.isEmpty || name is! String) return null;
    final avatar = json['avatar_url'];
    return CalendarSpace(
      id: id,
      name: name,
      avatarUrl: avatar is String && avatar.isNotEmpty ? avatar : null,
    );
  }

  /// One row of `GET /users/me/calendar/spaces`. The name is the metadata
  /// title in [language] when there is one, else the first title, else the
  /// slug.
  static CalendarSpace? fromSpacesRow(Object? json, String language) {
    if (json is! Map) return null;
    final id = json['id'];
    if (id is! String || id.isEmpty) return null;
    final metadata = json['metadata'];
    final rows = [
      if (metadata is Map) metadata,
      if (metadata is List) ...metadata.whereType<Map>(),
    ];
    String? title;
    for (final row in rows) {
      final t = row['title'];
      if (t is! String || t.isEmpty) continue;
      if ('${row['language']}'.toLowerCase() == language.toLowerCase()) {
        title = t;
        break;
      }
      title ??= t;
    }
    final slug = json['slug'];
    final avatar = json['avatar_url'];
    return CalendarSpace(
      id: id,
      name: title ?? (slug is String ? slug : ''),
      avatarUrl: avatar is String && avatar.isNotEmpty ? avatar : null,
    );
  }

  @override
  bool operator ==(Object other) =>
      other is CalendarSpace &&
      other.id == id &&
      other.name == name &&
      other.avatarUrl == avatarUrl;

  @override
  int get hashCode => Object.hash(id, name, avatarUrl);
}
