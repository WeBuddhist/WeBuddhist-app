/// v2 says "space" where v1 says "group" in JSON keys, word by word
/// (`_`-separated): `group_id` is `space_id`, `groups` is `spaces`,
/// `is_group_enrolled` is `is_space_enrolled`. Only keys change, never
/// values.
///
/// [v1KeysFromV2] turns a v2 response back into v1 names, so a v2 read can
/// keep the models (and cached JSON) its v1 read used. Only for responses
/// whose models never read a key with "space" in it.
Object? v1KeysFromV2(Object? data) {
  if (data is Map) {
    return <String, dynamic>{
      for (final entry in data.entries)
        _v1Key(entry.key.toString()): v1KeysFromV2(entry.value),
    };
  }
  if (data is List) return [for (final item in data) v1KeysFromV2(item)];
  return data;
}

const _toV1 = {'space': 'group', 'spaces': 'groups'};

String _v1Key(String key) {
  if (!key.contains('space')) return key;
  return key.split('_').map((part) => _toV1[part] ?? part).join('_');
}
