import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_pecha/core/config/api_config.dart';
import 'package:flutter_pecha/core/config/protected_routes.dart';
import 'package:flutter_pecha/core/error/exceptions.dart';
import 'package:flutter_pecha/core/network/interceptors/retry_interceptor.dart';
import 'package:flutter_pecha/features/space_create/data/space_create_remote_datasource.dart';
import 'package:flutter_pecha/features/space_create/domain/space_create_draft.dart';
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

ResponseBody _json(Object data, {int statusCode = 200}) {
  return ResponseBody.fromString(
    jsonEncode(data),
    statusCode,
    headers: {
      Headers.contentTypeHeader: [Headers.jsonContentType],
    },
  );
}

SpaceCreateRemoteDatasource _datasource(
  Future<ResponseBody> Function(RequestOptions) onFetch,
) {
  final dio = Dio(BaseOptions(baseUrl: 'https://example.test'));
  dio.httpClientAdapter = _FakeAdapter(onFetch);
  return SpaceCreateRemoteDatasource(dio: dio);
}

const _request = CreateSpaceRequest(
  metadata: [
    SpaceMetadataInput(
      language: 'en',
      title: 'Morning Sit',
      description: 'We sit together.',
    ),
    SpaceMetadataInput(language: 'zh-hans', title: '晨坐'),
  ],
  isPublic: false,
  avatarKey: 'images/logo.webp',
  bannerKey: 'images/banner.webp',
  traditionCode: 'tibetan',
);

void main() {
  group('CreateSpaceRequest.toJson', () {
    test('sends a COMMUNITY body with uppercase language codes', () {
      expect(_request.toJson(), {
        'space_type': 'COMMUNITY',
        'is_public': false,
        'avatar_key': 'images/logo.webp',
        'banner_key': 'images/banner.webp',
        'tradition_code': 'tibetan',
        'metadata': [
          {
            'language': 'EN',
            'title': 'Morning Sit',
            'description_long': 'We sit together.',
          },
          {'language': 'ZH-HANS', 'title': '晨坐'},
        ],
      });
    });

    test('always sends the tradition, and the banner only when set', () {
      const withTradition = CreateSpaceRequest(
        metadata: [SpaceMetadataInput(language: 'en', title: 'A')],
        isPublic: true,
        avatarKey: 'k',
        traditionCode: 'pali',
      );
      expect(withTradition.toJson()['tradition_code'], 'pali');
      expect(withTradition.toJson().containsKey('banner_key'), isFalse);
    });
  });

  group('SpaceCreateRemoteDatasource', () {
    test('createSpace posts to the CMS and returns the new id', () async {
      late RequestOptions sent;
      final datasource = _datasource((options) async {
        sent = options;
        return _json({'id': 'space-1'}, statusCode: 201);
      });

      final id = await datasource.createSpace(_request);

      expect(id, 'space-1');
      expect(sent.method, 'POST');
      expect(sent.path, ApiConfig.spacesV2Path);
      expect(sent.data, _request.toJson());
      // A network retry could create a second space.
      expect(sent.extra[RetryInterceptor.noRetryKey], isTrue);
    });

    test('publishSpace patches the status to PUBLISHED', () async {
      late RequestOptions sent;
      final datasource = _datasource((options) async {
        sent = options;
        return _json({'id': 'space-1', 'status': 'PUBLISHED'});
      });

      await datasource.publishSpace('space-1');

      expect(sent.method, 'PATCH');
      expect(sent.path, '${ApiConfig.spacesV2Path}/space-1/status');
      expect(sent.data, {'status': 'PUBLISHED'});
    });

    test('a name the filter refuses becomes SpaceNameRejectedException', () {
      final datasource = _datasource(
        (_) async => _json({
          'detail': {
            'success': false,
            'code': 'INAPPROPRIATE_LANGUAGE',
            'message': 'The group name contains inappropriate language.',
          },
        }, statusCode: 400),
      );

      expect(
        datasource.createSpace(_request),
        throwsA(isA<SpaceNameRejectedException>()),
      );
    });

    test('other failures stay server errors', () {
      final datasource = _datasource(
        (_) async => _json({'detail': 'boom'}, statusCode: 500),
      );

      expect(datasource.createSpace(_request), throwsA(isA<ServerException>()));
    });

    test('uploadImageBytes returns the media key', () async {
      late RequestOptions sent;
      final datasource = _datasource((options) async {
        sent = options;
        return _json({'key': 'images/abc.webp', 'url': 'https://x'});
      });

      final key = await datasource.uploadImageBytes([1, 2, 3], 'logo.png');

      expect(key, 'images/abc.webp');
      expect(sent.path, ApiConfig.mediaUploadsV2Path);
      final form = sent.data as FormData;
      expect(form.files.single.key, 'file');
      expect(form.files.single.value.filename, 'logo.png');
    });

    test('fetchTraditions parses the catalogue', () async {
      final datasource = _datasource(
        (_) async => _json({
          'traditions': [
            {'code': 'chinese', 'name': 'Mahayana'},
            {'code': 'pali', 'name': 'Theravada'},
          ],
        }),
      );

      final traditions = await datasource.fetchTraditions();

      expect(traditions.map((t) => t.code), ['chinese', 'pali']);
    });
  });

  test('every v2 call sends the sign-in token', () {
    bool sendsToken(String path) =>
        ProtectedRoutes.isProtected(path) || ProtectedRoutes.isOptional(path);

    expect(sendsToken(ApiConfig.spacesV2Path), isTrue);
    expect(sendsToken('${ApiConfig.spacesV2Path}/space-1/status'), isTrue);
    expect(sendsToken(ApiConfig.mediaUploadsV2Path), isTrue);
  });
}
