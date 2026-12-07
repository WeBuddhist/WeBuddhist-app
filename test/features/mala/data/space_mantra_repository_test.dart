import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_pecha/core/error/exceptions.dart';
import 'package:flutter_pecha/core/error/failures.dart';
import 'package:flutter_pecha/features/mala/data/datasources/space_mantra_remote_datasource.dart';
import 'package:flutter_pecha/features/mala/data/models/space_mantra_model.dart';
import 'package:flutter_pecha/features/mala/data/repositories/space_mantra_repository_impl.dart';
import 'package:flutter_pecha/features/mala/domain/entities/mala_skin.dart';
import 'package:flutter_pecha/features/mala/domain/entities/space_mala_draft.dart';
import 'package:flutter_test/flutter_test.dart';

SpaceMantraModel _model(String id) => SpaceMantraModel(
  id: id,
  metadata: const [
    SpaceMantraMetadataModel(
      language: 'EN',
      title: 'Tara',
      mantra: 'ༀ་ཏཱ་རེ།',
      pronunciation: 'Om Tare',
    ),
  ],
);

class _FakeDatasource implements SpaceMantraRemoteDatasource {
  List<SpaceMantraModel> listed = const [];
  Set<String> platform = const {};
  Object? platformError;
  Object? listError;
  Object? createError;
  Object? uploadError;
  Map<String, dynamic>? createdBody;
  final calls = <String>[];

  @override
  Dio get dio => throw UnimplementedError();

  @override
  Future<List<SpaceMantraModel>> list(String spaceId) async {
    calls.add('list $spaceId');
    if (listError != null) throw listError!;
    return listed;
  }

  @override
  Future<Set<String>> platformIds() async {
    if (platformError != null) throw platformError!;
    return platform;
  }

  @override
  Future<SpaceMantraModel> create(Map<String, dynamic> body) async {
    calls.add('create');
    createdBody = body;
    if (createError != null) throw createError!;
    return _model('new');
  }

  @override
  Future<String> uploadImage(String mantraId, File file) async {
    calls.add('upload $mantraId');
    if (uploadError != null) throw uploadError!;
    return 'images/key.webp';
  }

  @override
  Future<void> setDeityImage(String mantraId, String imageKey) async {
    calls.add('deity $mantraId $imageKey');
  }

  @override
  Future<List<MalaSkin>> skins(String spaceId) async => const [];
}

/// Answers every request with [body] and records what was sent.
class _Adapter implements HttpClientAdapter {
  _Adapter(this.body);

  final Object body;
  final requests = <RequestOptions>[];

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    requests.add(options);
    return ResponseBody.fromString(
      jsonEncode(body),
      200,
      headers: {
        Headers.contentTypeHeader: [Headers.jsonContentType],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}

SpaceMantraRemoteDatasource _source(_Adapter adapter) =>
    SpaceMantraRemoteDatasource(
      dio: Dio(BaseOptions(baseUrl: 'https://api.test/api/v1'))
        ..httpClientAdapter = adapter,
    );

const _draft = SpaceMalaDraft(name: 'Tara', script: 'ༀ་ཏཱ་རེ།');

void main() {
  group('SpaceMantraRepositoryImpl', () {
    late _FakeDatasource datasource;
    late SpaceMantraRepositoryImpl repository;

    setUp(() {
      datasource = _FakeDatasource();
      repository = SpaceMantraRepositoryImpl(datasource: datasource);
    });

    test('getSpaceMalas drops mantras with nothing to show', () async {
      datasource.listed = [_model('a'), const SpaceMantraModel(id: 'b')];
      final result = await repository.getSpaceMalas('g1', language: 'en');
      final malas = result.getOrElse((_) => throw StateError('failed'));
      expect(malas.map((m) => m.id), ['a']);
    });

    test('getSpaceMalas leaves out the platform''s mantras', () async {
      datasource.listed = [_model('p1'), _model('a'), _model('p2')];
      datasource.platform = {'p1', 'p2'};
      final result = await repository.getSpaceMalas('g1', language: 'en');
      final malas = result.getOrElse((_) => throw StateError('failed'));
      expect(malas.map((m) => m.id), ['a']);
    });

    test('getSpaceMalas fails when the platform list cannot load', () async {
      datasource.listed = [_model('p1')];
      datasource.platformError = DioException(
        requestOptions: RequestOptions(),
        type: DioExceptionType.connectionError,
      );
      final result = await repository.getSpaceMalas('g1', language: 'en');
      expect(result.isLeft(), isTrue);
    });

    test('a 403 on the space list stays an AuthorizationFailure', () async {
      datasource.listError = const AuthorizationException('Forbidden');
      final result = await repository.getSpaceMalas('g1', language: 'en');
      expect(
        result.fold((failure) => failure, (_) => null),
        isA<AuthorizationFailure>(),
      );
    });

    test('createSpaceMala sends the built body and skips the image', () async {
      final result = await repository.createSpaceMala(
        'g1',
        _draft,
        language: 'bo',
      );
      final created = result.getOrElse((_) => throw StateError('failed'));
      expect(created.mala.id, 'new');
      expect(created.imageSaved, isTrue);
      expect(datasource.calls, ['create']);
      expect(datasource.createdBody?['owner_id'], 'g1');
      expect(
        (datasource.createdBody?['metadata'] as List).single['language'],
        'BO',
      );
    });

    test('createSpaceMala uploads the image after creating', () async {
      final result = await repository.createSpaceMala(
        'g1',
        _draft,
        language: 'en',
        image: File('cover.jpg'),
      );
      expect(result.isRight(), isTrue);
      expect(datasource.calls, [
        'create',
        'upload new',
        'deity new images/key.webp',
      ]);
    });

    test('a failed image keeps the mala', () async {
      datasource.uploadError = Exception('S3 down');
      final result = await repository.createSpaceMala(
        'g1',
        _draft,
        language: 'en',
        image: File('cover.jpg'),
      );
      final created = result.getOrElse((_) => throw StateError('failed'));
      expect(created.mala.id, 'new');
      expect(created.imageSaved, isFalse);
    });

    test('a failed create is a Failure and uploads nothing', () async {
      datasource.createError = DioException(
        requestOptions: RequestOptions(path: '/mantras'),
        response: Response(
          requestOptions: RequestOptions(path: '/mantras'),
          statusCode: 403,
        ),
        type: DioExceptionType.badResponse,
      );
      final result = await repository.createSpaceMala(
        'g1',
        _draft,
        language: 'en',
        image: File('cover.jpg'),
      );
      expect(result.getLeft().toNullable(), isA<Failure>());
      expect(datasource.calls, ['create']);
    });
  });

  group('SpaceMantraRemoteDatasource', () {
    test('list asks for the space on v2 and reads "mantras"', () async {
      final adapter = _Adapter({
        'mantras': [_model('a').toJson()],
      });
      final models = await _source(adapter).list('g1');
      expect(models.single.id, 'a');
      final request = adapter.requests.single;
      expect(request.uri.path, '/api/v2/mantras');
      expect(request.uri.queryParameters, {
        'owner_type': 'space',
        'owner_id': 'g1',
      });
    });

    test('platformIds asks for the platform list on v2', () async {
      final adapter = _Adapter({
        'mantras': [_model('p1').toJson(), _model('p2').toJson()],
      });
      expect(await _source(adapter).platformIds(), {'p1', 'p2'});
      final request = adapter.requests.single;
      expect(request.uri.path, '/api/v2/mantras');
      expect(request.uri.queryParameters, isEmpty);
    });

    test('list also reads a bare list', () async {
      final adapter = _Adapter([_model('a').toJson()]);
      expect((await _source(adapter).list('g1')).single.id, 'a');
    });

    test('create posts to v2 and needs an id back', () async {
      final adapter = _Adapter({'id': ''});
      await expectLater(_source(adapter).create({}), throwsA(anything));
      expect(adapter.requests.single.method, 'POST');
      expect(adapter.requests.single.uri.path, '/api/v2/mantras');
    });

    test('setDeityImage replaces the gallery with one default image', () async {
      final adapter = _Adapter({});
      await _source(adapter).setDeityImage('m1', 'k');
      final request = adapter.requests.single;
      expect(request.method, 'PUT');
      expect(request.uri.path, '/api/v2/mantras/m1/deity-images');
      expect(request.data, [
        {'image_key': 'k', 'is_default': true, 'display_order': 0},
      ]);
    });

    test('skins asks for the space on v2', () async {
      final adapter = _Adapter({
        'mala_skins': [
          {'id': 's', 'name': 'jade', 'url': 'https://s3/s.webp'},
        ],
      });
      final skins = await _source(adapter).skins('g1');
      expect(skins.single.id, 's');
      expect(adapter.requests.single.uri.path, '/api/v2/mala-skins');
      expect(adapter.requests.single.uri.queryParameters['owner_id'], 'g1');
    });
  });
}
