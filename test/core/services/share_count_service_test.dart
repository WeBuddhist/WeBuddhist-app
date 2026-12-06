import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_pecha/core/analytics/share_analytics.dart';
import 'package:flutter_pecha/core/config/protected_routes.dart';
import 'package:flutter_pecha/core/network/interceptors/retry_interceptor.dart';
import 'package:flutter_pecha/core/services/share_count/share_count_remote_datasource.dart';
import 'package:flutter_pecha/core/services/share_count/share_count_service.dart';
import 'package:flutter_test/flutter_test.dart';

class _FailingAdapter extends _FakeAdapter {
  _FailingAdapter(this.type, {required this.failures})
    : super(201, {'share_count': 5});

  final DioExceptionType type;
  final int failures;
  int calls = 0;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    if (calls++ < failures) {
      throw DioException(requestOptions: options, type: type);
    }
    return super.fetch(options, requestStream, cancelFuture);
  }
}

class _FakeAdapter implements HttpClientAdapter {
  _FakeAdapter(this.status, this.body);

  final int status;
  final Object body;
  RequestOptions? request;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    request = options;
    return ResponseBody.fromString(
      jsonEncode(body),
      status,
      headers: {
        Headers.contentTypeHeader: [Headers.jsonContentType],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}

void main() {
  ShareCountService service(_FakeAdapter adapter) {
    final dio = Dio(BaseOptions(baseUrl: 'https://api.example.com'));
    dio.httpClientAdapter = adapter;
    return ShareCountService(
      remoteDatasource: ShareCountRemoteDatasource(
        dio: dio,
        retryDelays: const [Duration.zero, Duration.zero, Duration.zero],
      ),
    );
  }

  test('reads a count past the cache', () async {
    final adapter = _FakeAdapter(200, {'share_count': 4, 'counted': null});

    expect(await service(adapter).fetchCount(ShareSurface.verse, 'v1'), 4);
    expect(adapter.request!.path, '/share/count');
    expect(adapter.request!.queryParameters, {
      'content_type': 'verse',
      'content_id': 'v1',
    });
    expect(adapter.request!.extra['no_cache'], isTrue);
  });

  test('records a share, without interceptor retries', () async {
    final adapter = _FakeAdapter(201, {'share_count': 5, 'counted': true});

    final count = await service(adapter).trackShare(
      ShareSurface.post,
      'p1',
      format: 'text',
      channel: 'com.whatsapp',
    );

    expect(count, 5);
    expect(adapter.request!.method, 'POST');
    expect(adapter.request!.path, '/share/track');
    expect(adapter.request!.data, {
      'content_type': 'post',
      'content_id': 'p1',
      'format': 'text',
      'platform': 'android',
      'channel': 'com.whatsapp',
    });
    expect(adapter.request!.extra[RetryInterceptor.noRetryKey], isTrue);
  });

  for (final type in [
    DioExceptionType.connectionError,
    DioExceptionType.connectionTimeout,
  ]) {
    test('resends a share that never left the device (${type.name})', () async {
      final brief = _FailingAdapter(type, failures: 2);
      expect(await service(brief).trackShare(ShareSurface.post, 'p'), 5);
      expect(brief.calls, 3);

      final offline = _FailingAdapter(type, failures: 99);
      expect(await service(offline).trackShare(ShareSurface.post, 'p'), isNull);
      expect(offline.calls, 4);
    });
  }

  for (final type in [
    DioExceptionType.sendTimeout,
    DioExceptionType.receiveTimeout,
    DioExceptionType.unknown,
  ]) {
    test(
      'never resends a share that may have arrived (${type.name})',
      () async {
        final adapter = _FailingAdapter(type, failures: 1);
        expect(
          await service(adapter).trackShare(ShareSurface.post, 'p'),
          isNull,
        );
        expect(adapter.calls, 1);
      },
    );
  }

  test('a connection lost after sending is not resent', () async {
    // A real socket: pins how Dio reports it, which the resend relies on.
    final overrides = HttpOverrides.current;
    HttpOverrides.global = null;
    addTearDown(() => HttpOverrides.global = overrides);
    final server = await ServerSocket.bind(InternetAddress.loopbackIPv4, 0);
    addTearDown(server.close);
    var requests = 0;
    server.listen((socket) {
      socket.listen((_) {
        requests++;
        socket.destroy();
      }, onError: (_) {});
    });
    final remote = ShareCountRemoteDatasource(
      dio: Dio(BaseOptions(baseUrl: 'http://127.0.0.1:${server.port}')),
      retryDelays: const [Duration.zero],
    );

    await expectLater(
      remote.trackShare(ShareSurface.post, 'p'),
      throwsA(isA<DioException>()),
    );
    expect(requests, 1);
  });

  test('drops a blank channel and cuts a long one', () async {
    final adapter = _FakeAdapter(201, {'share_count': 1});
    await service(adapter).trackShare(ShareSurface.post, 'p', channel: ' ');
    expect((adapter.request!.data as Map).containsKey('channel'), isFalse);

    await service(
      adapter,
    ).trackShare(ShareSurface.post, 'p', channel: 'x' * 300);
    expect((adapter.request!.data as Map)['channel'], hasLength(255));
  });

  test('failures come back as null', () async {
    final failed = service(_FakeAdapter(500, {}));
    expect(await failed.fetchCount(ShareSurface.verse, 'v'), isNull);
    expect(await failed.trackShare(ShareSurface.verse, 'v'), isNull);
    final empty = service(_FakeAdapter(200, {}));
    expect(await empty.fetchCount(ShareSurface.verse, 'v'), isNull);
  });

  test('recording sends a token when there is one', () {
    expect(ProtectedRoutes.isOptional('/share/track'), isTrue);
    expect(ProtectedRoutes.isProtected('/share/track'), isFalse);
  });
}
