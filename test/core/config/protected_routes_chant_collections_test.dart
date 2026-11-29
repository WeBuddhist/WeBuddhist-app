import 'package:flutter_pecha/core/config/api_config.dart';
import 'package:flutter_pecha/core/config/protected_routes.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('v2 chant books are protected, so the token is always attached', () {
    // The list is the signed-in user's own books (`owner_id=me`), and every
    // write and completion is theirs.
    const base = ApiConfig.chantCollectionsV2Path;
    for (final path in [
      base,
      '$base/images',
      '$base/c1',
      '$base/c1/items',
      '$base/c1/items/i1',
      '$base/c1/completions',
      '$base/c1/completions/days',
    ]) {
      expect(ProtectedRoutes.isProtected(path), isTrue, reason: path);
    }
  });
}
