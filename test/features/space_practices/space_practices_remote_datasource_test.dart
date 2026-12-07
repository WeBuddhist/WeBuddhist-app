import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_pecha/core/config/api_config.dart';
import 'package:flutter_pecha/core/config/protected_routes.dart';
import 'package:flutter_pecha/core/error/exceptions.dart';
import 'package:flutter_pecha/core/network/interceptors/retry_interceptor.dart';
import 'package:flutter_pecha/core/network/v2_keys.dart';
import 'package:flutter_pecha/features/space_practices/data/space_practices_remote_datasource.dart';
import 'package:flutter_pecha/features/space_practices/domain/space_accumulator_models.dart';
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

SpacePracticesRemoteDatasource _datasource(
  Future<ResponseBody> Function(RequestOptions) onFetch,
) {
  final dio = Dio(BaseOptions(baseUrl: 'https://example.test'));
  dio.httpClientAdapter = _FakeAdapter(onFetch);
  return SpacePracticesRemoteDatasource(dio: dio);
}

final _request = SpaceAccumulatorRequest(
  texts: const [
    SpaceAccumulatorText(
      language: 'en',
      title: 'Tara 100k',
      description: 'Together.',
    ),
    SpaceAccumulatorText(language: 'zh-hans', title: '度母', description: '共修'),
  ],
  imageKey: 'images/cover.webp',
  targetCount: 100000,
  startDate: DateTime(2026, 12, 8),
  endDate: DateTime(2027, 1, 8),
  mantraId: 'm1',
  links: const [SpaceAccumulatorLink(url: ' https://youtu.be/x ')],
);

void main() {
  group('SpaceAccumulatorRequest', () {
    test('create body names the space and leaves out what was not chosen', () {
      final json = _request.toCreateJson('s1');
      expect(json['owner_type'], 'space');
      expect(json['owner_id'], 's1');
      expect(json['metadata'], [
        {'language': 'EN', 'title': 'Tara 100k', 'description': 'Together.'},
        {'language': 'ZH-HANS', 'title': '度母', 'description': '共修'},
      ]);
      expect(json['image_key'], 'images/cover.webp');
      expect(json['target_count'], 100000);
      expect(json['start_date'], '2026-12-08T00:00:00.000Z');
      expect(json['end_date'], '2027-01-08T23:59:59.000Z');
      expect(json['mantra_id'], 'm1');
      expect(json['links'], [
        {'url': 'https://youtu.be/x'},
      ]);
      expect(json.containsKey('accumulator_id'), isFalse);
      expect(json.containsKey('mala_image_id'), isFalse);
    });

    test('edit body sends preset, mantra and bead even when null', () {
      const request = SpaceAccumulatorRequest(
        texts: [
          SpaceAccumulatorText(language: 'en', title: 'T', description: 'D'),
        ],
      );
      final json = request.toUpdateJson();
      expect(json.containsKey('accumulator_id'), isTrue);
      expect(json['accumulator_id'], isNull);
      expect(json['mantra_id'], isNull);
      expect(json['mala_image_id'], isNull);
      // A kept cover, target or date is left out so the backend keeps it.
      expect(json.containsKey('image_key'), isFalse);
      expect(json.containsKey('target_count'), isFalse);
      expect(json.containsKey('start_date'), isFalse);
      expect(json.containsKey('owner_type'), isFalse);
    });
  });

  test('SpaceAccumulatorLink.isValid needs an http(s) address', () {
    expect(SpaceAccumulatorLink.isValid('https://youtu.be/x'), isTrue);
    expect(SpaceAccumulatorLink.isValid(' http://a.org '), isTrue);
    expect(SpaceAccumulatorLink.isValid('youtu.be/x'), isFalse);
    expect(SpaceAccumulatorLink.isValid('ftp://a.org'), isFalse);
    expect(SpaceAccumulatorLink.isValid(''), isFalse);
  });

  test('an accumulator with no metadata rows opens with its own title', () {
    final detail = SpaceAccumulatorDetail.fromJson({
      'id': 'a1',
      'metadata': <Object>[],
      'title': ' Old Tara ',
      'description': 'From before titles were translated.',
    });

    expect(detail.texts.single.language, 'en');
    expect(detail.texts.single.title, 'Old Tara');
    expect(
      detail.texts.single.description,
      'From before titles were translated.',
    );
  });

  test('SpaceAccumulatorDetail reads the manage view', () {
    final detail = SpaceAccumulatorDetail.fromJson({
      'id': 'a1',
      'metadata': [
        {'language': 'EN', 'title': 'Tara', 'description': 'Together.'},
        {'language': '', 'title': 'dropped'},
      ],
      'image_key': 'images/cover.webp',
      'image': {'thumbnail': 't.jpg', 'medium': 'm.jpg'},
      'target_count': 5000,
      'start_date': '2026-12-08T00:00:00Z',
      'end_date': null,
      'preset_accumulator_id': 'p1',
      'own_mantra_id': 'm1',
      'own_mala_image_id': 'skin1',
      'links': [
        {
          'id': 'l1',
          'url': 'https://a.org',
          'title': 'A',
          'link_type': 'OTHER',
        },
      ],
    });
    expect(detail.texts, const [
      SpaceAccumulatorText(
        language: 'en',
        title: 'Tara',
        description: 'Together.',
      ),
    ]);
    expect(detail.imageKey, 'images/cover.webp');
    expect(detail.imageUrl, 'm.jpg');
    expect(detail.targetCount, 5000);
    expect(detail.startDate, DateTime(2026, 12, 8));
    expect(detail.endDate, isNull);
    expect(detail.presetId, 'p1');
    expect(detail.mantraId, 'm1');
    expect(detail.malaSkinId, 'skin1');
    expect(detail.links, const [
      SpaceAccumulatorLink(url: 'https://a.org', title: 'A'),
    ]);
  });

  group('SpaceMantraOption', () {
    test('uses the title, else the mantra text, and knows a space mantra', () {
      final option = SpaceMantraOption.fromJson({
        'id': 'm1',
        'owner_space_id': 's1',
        'metadata': [
          {'language': 'EN', 'title': 'Green Tara', 'mantra': 'Om tare'},
          {'language': 'BO', 'title': '', 'mantra': 'ཨོཾ་ཏཱ་རེ།'},
        ],
      });
      expect(option.isSpaceOwned, isTrue);
      expect(option.titleFor('en'), 'Green Tara');
      expect(option.titleFor('bo'), 'ཨོཾ་ཏཱ་རེ།');
      expect(option.titleFor('vi'), 'Green Tara');
    });

    test('a library mantra is not the space\'s own', () {
      final option = SpaceMantraOption.fromJson({
        'id': 'm2',
        'owner_space_id': null,
        'metadata': const [],
      });
      expect(option.isSpaceOwned, isFalse);
      expect(option.titleFor('en'), '');
    });
  });

  group('SpacePracticesRemoteDatasource', () {
    test(
      'createAccumulator posts to /accumulations and returns the id',
      () async {
        late RequestOptions sent;
        final datasource = _datasource((options) async {
          sent = options;
          return _json({'id': 'a1'}, statusCode: 201);
        });
        final id = await datasource.createAccumulator('s1', _request);
        expect(id, 'a1');
        expect(sent.method, 'POST');
        expect(sent.path, ApiConfig.accumulationsV2Path);
        expect((sent.data as Map)['owner_id'], 's1');
        // A network retry could create it twice.
        expect(sent.extra[RetryInterceptor.noRetryKey], isTrue);
      },
    );

    test('fetchAccumulatorForEdit asks for the manage view', () async {
      late RequestOptions sent;
      final datasource = _datasource((options) async {
        sent = options;
        return _json({'id': 'a1', 'metadata': const []});
      });
      final detail = await datasource.fetchAccumulatorForEdit('a1');
      expect(detail.id, 'a1');
      expect(sent.path, '${ApiConfig.accumulationsV2Path}/a1');
      expect(sent.queryParameters['view'], 'manage');
    });

    test('updateAccumulator patches and deleteAccumulator deletes', () async {
      final calls = <String>[];
      final datasource = _datasource((options) async {
        calls.add('${options.method} ${options.path}');
        return _json(const {});
      });
      await datasource.updateAccumulator('a1', _request);
      await datasource.deleteAccumulator('a1');
      expect(calls, [
        'PATCH ${ApiConfig.accumulationsV2Path}/a1',
        'DELETE ${ApiConfig.accumulationsV2Path}/a1',
      ]);
    });

    test('fetchSpaceMantras lists the space\'s and the library\'s', () async {
      late RequestOptions sent;
      final datasource = _datasource((options) async {
        sent = options;
        return _json({
          'mantras': [
            {'id': 'm1', 'metadata': const []},
            {'no_id': true},
          ],
        });
      });
      final mantras = await datasource.fetchSpaceMantras('s1', language: 'en');
      expect(mantras.map((m) => m.id), ['m1']);
      expect(sent.path, ApiConfig.mantrasV2Path);
      expect(sent.queryParameters, {
        'owner_type': 'space',
        'owner_id': 's1',
        'language': 'en',
      });
    });

    test('a 403 is an AuthorizationException', () async {
      final datasource = _datasource(
        (_) async => _json({'detail': 'no'}, statusCode: 403),
      );
      expect(
        () => datasource.deleteAccumulator('a1'),
        throwsA(isA<AuthorizationException>()),
      );
    });
  });

  test('the accumulator and mantra routes send the token', () {
    for (final path in [
      ApiConfig.accumulationsV2Path,
      '${ApiConfig.accumulationsV2Path}/a1',
      ApiConfig.mantrasV2Path,
    ]) {
      expect(ProtectedRoutes.isProtected(path), isTrue, reason: path);
    }
    expect(
      ProtectedRoutes.isProtected(ApiConfig.spacePracticesV2Path) ||
          ProtectedRoutes.isOptional(ApiConfig.spacePracticesV2Path),
      isTrue,
    );
  });

  test('v1KeysFromV2 renames space keys word by word, never values', () {
    final out = v1KeysFromV2({
      'space_id': 'space',
      'spaces': [
        {'is_space_enrolled': true, 'spacecraft': 1},
      ],
      'practices': [
        {'space_name': 'S'},
      ],
    });
    expect(out, {
      'group_id': 'space',
      'groups': [
        {'is_group_enrolled': true, 'spacecraft': 1},
      ],
      'practices': [
        {'group_name': 'S'},
      ],
    });
  });
}
