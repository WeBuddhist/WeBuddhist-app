import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_pecha/core/network/token_provider.dart';
import 'package:flutter_pecha/features/group_chat/data/datasource/speech_to_text_remote_datasource.dart';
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

class _Token implements TokenProvider {
  _Token(this._get);

  final Future<String?> Function() _get;

  @override
  Future<String?> getToken() => _get();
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

void main() {
  late Directory dir;
  late String audioPath;

  setUp(() async {
    dir = await Directory.systemTemp.createTemp('stt_test');
    audioPath = '${dir.path}/prayer.m4a';
    await File(audioPath).writeAsBytes([0, 1, 2, 3]);
  });

  tearDown(() => dir.delete(recursive: true));

  SpeechToTextRemoteDatasource datasource(
    Future<ResponseBody> Function(RequestOptions) onFetch, {
    TokenProvider? token,
  }) {
    final dio = Dio()..httpClientAdapter = _FakeAdapter(onFetch);
    return SpeechToTextRemoteDatasource(
      dio: dio,
      baseUrl: 'https://stt.example.test',
      tokenProvider: token,
    );
  }

  Future<Object?> authorizationSent(TokenProvider? token) async {
    late RequestOptions sent;
    final stt = datasource((options) async {
      sent = options;
      return _json(200, {'text': 'hello', 'language': 'en'});
    }, token: token);
    await stt.transcribe(audioPath);
    return sent.headers['Authorization'];
  }

  test('sends the backend access token', () async {
    expect(
      await authorizationSent(_Token(() async => 'access-1')),
      'Bearer access-1',
    );
  });

  test('without a token the clip goes anonymously', () async {
    expect(await authorizationSent(_Token(() async => null)), isNull);
    expect(await authorizationSent(null), isNull);
  });

  test('a token that cannot be had does not cost the transcript', () async {
    expect(
      await authorizationSent(_Token(() async => throw StateError('expired'))),
      isNull,
    );
  });

  test('posts the recording and language, returns the text', () async {
    late RequestOptions sent;
    final stt = datasource((options) async {
      sent = options;
      return _json(200, {
        'text': " Please pray for my mother's recovery. ",
        'language': 'EN',
      });
    });

    final text = await stt.transcribe(audioPath, language: 'en');

    expect(text, "Please pray for my mother's recovery.");
    expect(sent.method, 'POST');
    expect(
      sent.uri.toString(),
      'https://stt.example.test/api/v1/stt/transcribe',
    );
    final form = sent.data as FormData;
    expect(Map.fromEntries(form.fields), {'language': 'en'});
    expect(form.files.single.key, 'audio');
    expect(form.files.single.value.filename, 'prayer.m4a');
  });

  test('leaves the language out when none is given', () async {
    late RequestOptions sent;
    final stt = datasource((options) async {
      sent = options;
      return _json(200, {'text': 'hello', 'language': null});
    });

    await stt.transcribe(audioPath);

    expect((sent.data as FormData).fields, isEmpty);
  });

  test('no speech heard is an empty string', () async {
    final stt = datasource(
      (_) async => _json(200, {'text': '', 'language': null}),
    );

    expect(await stt.transcribe(audioPath), isEmpty);
  });

  test('a refusal carries the worker detail', () async {
    final stt = datasource(
      (_) async => _json(413, {'detail': 'Recording is too long.'}),
    );

    await expectLater(
      stt.transcribe(audioPath),
      throwsA(
        isA<SpeechToTextException>().having(
          (e) => e.detail,
          'detail',
          'Recording is too long.',
        ),
      ),
    );
  });

  test('no answer has no detail', () async {
    final stt = datasource(
      (options) async =>
          throw DioException.connectionError(
            requestOptions: options,
            reason: 'offline',
          ),
    );

    await expectLater(
      stt.transcribe(audioPath),
      throwsA(
        isA<SpeechToTextException>().having((e) => e.detail, 'detail', isNull),
      ),
    );
  });
}
