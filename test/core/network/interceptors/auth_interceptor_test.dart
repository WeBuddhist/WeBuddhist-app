import 'package:dio/dio.dart';
import 'package:flutter_pecha/core/config/api_config.dart';
import 'package:flutter_pecha/core/network/interceptors/auth_interceptor.dart';
import 'package:flutter_pecha/core/network/token_provider.dart';
import 'package:flutter_pecha/core/utils/app_logger.dart';
import 'package:flutter_test/flutter_test.dart';

class _Token implements TokenProvider {
  @override
  Future<String?> getToken() async => 'token';
}

class _Handler extends RequestInterceptorHandler {
  RequestOptions? passed;

  @override
  void next(RequestOptions requestOptions) => passed = requestOptions;
}

Future<RequestOptions> _send(RequestOptions options) async {
  final handler = _Handler();
  final interceptor = AuthInterceptor(_Token(), AppLogger('test'));
  interceptor.onRequest(options, handler);
  // onRequest awaits the token before passing the request on.
  await Future<void>.delayed(Duration.zero);
  return handler.passed!;
}

void main() {
  test('a protected route gets the token', () async {
    final sent = await _send(
      RequestOptions(path: ApiConfig.accumulationsV2Path),
    );
    expect(sent.headers['Authorization'], 'Bearer token');
  });

  test('an anonymous request goes without it', () async {
    final sent = await _send(
      RequestOptions(
        path: ApiConfig.accumulationsV2Path,
        extra: {AuthInterceptor.anonymousKey: true},
      ),
    );
    expect(sent.headers.containsKey('Authorization'), isFalse);
  });
}
