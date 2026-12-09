import 'package:flutter_pecha/core/config/api_config.dart';
import 'package:flutter_pecha/core/config/protected_routes.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('mala request routes always send the token', () {
    // Without it the server answers 403 "Not authenticated", which the form
    // shows as "Only space admins can request a mala".
    const space = '${ApiConfig.spacesV2Path}/127792ce';
    for (final path in [
      '$space/mala-requests',
      '$space/mala-requests/images',
      '$space/mala-requests/r1',
    ]) {
      expect(ProtectedRoutes.isProtected(path), isTrue, reason: path);
    }
  });

  test('the public spaces feed is not caught by it', () {
    expect(
      ProtectedRoutes.isProtected(ApiConfig.spacesFeedV2Path),
      isFalse,
    );
  });
}
