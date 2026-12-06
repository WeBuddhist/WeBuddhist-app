import 'package:flutter_pecha/core/config/api_config.dart';
import 'package:flutter_pecha/core/config/protected_routes.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('v2 event participation sends the token', () {
    for (final path in [
      '${ApiConfig.eventsV2Path}/e1/participants',
      '${ApiConfig.eventsV2Path}/e1/participants/me',
    ]) {
      expect(ProtectedRoutes.isProtected(path), isTrue, reason: path);
    }
  });

  test('v2 event list and detail, and v1 today, send the token when there is one', () {
    // Without it `is_joined` is always false.
    for (final path in [
      ApiConfig.eventsV2Path,
      '${ApiConfig.eventsV2Path}/e1',
      '/events/today',
    ]) {
      expect(ProtectedRoutes.isOptional(path), isTrue, reason: path);
    }
  });
}
