import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_pecha/core/error/exception_mapper.dart';
import 'package:flutter_pecha/core/error/exceptions.dart';
import 'package:flutter_pecha/core/error/failures.dart';
import 'package:flutter_pecha/core/error/load_error_kind.dart';
import 'package:flutter_pecha/core/network/interceptors/error_interceptor.dart';
import 'package:flutter_pecha/core/utils/app_logger.dart';
import 'package:flutter_pecha/features/plans/data/datasource/plans_remote_datasource.dart';
import 'package:flutter_test/flutter_test.dart';

class _FakeAdapter implements HttpClientAdapter {
  _FakeAdapter(this._onFetch);

  final Future<ResponseBody> Function(RequestOptions options) _onFetch;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) => _onFetch(options);

  @override
  void close({bool force = false}) {}
}

ResponseBody _json(int statusCode, Object body) {
  return ResponseBody.fromString(
    jsonEncode(body),
    statusCode,
    headers: {
      Headers.contentTypeHeader: [Headers.jsonContentType],
    },
  );
}

/// The datasource on a client with the app's error interceptor, answering
/// every request with [onFetch].
PlansRemoteDatasource _datasource(
  Future<ResponseBody> Function(RequestOptions) onFetch,
) {
  final dio =
      Dio(BaseOptions(baseUrl: 'https://api.example.test'))
        ..httpClientAdapter = _FakeAdapter(onFetch)
        ..interceptors.add(ErrorInterceptor(AppLogger('PlansTest')));
  return PlansRemoteDatasource(dio: dio);
}

/// What the repository makes of what the datasource threw.
Future<Failure> _failureOf(Future<Object?> call) async {
  try {
    await call;
  } catch (e) {
    return ExceptionMapper.map(e, context: 'getPlans');
  }
  fail('expected the call to throw');
}

void main() {
  const params = PlansQueryParams(language: 'en');

  group('a failed request keeps its type', () {
    test('a server error is a server failure, without the Dio text', () async {
      final datasource = _datasource((_) async => _json(500, {'detail': 'boom'}));

      final failure = await _failureOf(datasource.fetchPlans(queryParams: params));

      expect(failure, isA<ServerFailure>());
      expect(failure.message, isNot(contains('DioException')));
      expect(failure.message, isNot(contains('Exception:')));
      expect(loadErrorKindOf(failure), LoadErrorKind.server);
    });

    test('no connection is a network failure', () async {
      final datasource = _datasource(
        (options) async =>
            throw DioException.connectionError(
              requestOptions: options,
              reason: 'offline',
            ),
      );

      final failure = await _failureOf(
        datasource.fetchPlans(queryParams: params),
      );

      expect(failure, isA<NetworkFailure>());
      expect(loadErrorKindOf(failure), LoadErrorKind.connection);
    });

    test('a plan that is not there is not found', () async {
      final datasource = _datasource(
        (_) async => _json(404, {'detail': 'Plan not found'}),
      );

      await expectLater(
        datasource.getPlanById('missing'),
        throwsA(
          isA<DioException>().having(
            (e) => e.error,
            'error',
            isA<NotFoundException>(),
          ),
        ),
      );
    });
  });
}
