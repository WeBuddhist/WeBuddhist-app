import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_pecha/features/group_profile/data/datasource/group_profile_remote_datasource.dart';
import 'package:flutter_pecha/features/group_profile/domain/entities/group_practice.dart';
import 'package:flutter_pecha/features/practice/data/datasource/space_chant_books_remote_datasource.dart';
import 'package:flutter_test/flutter_test.dart';

/// Records the request URI and answers with an empty practices page.
class _RecordingAdapter implements HttpClientAdapter {
  Uri? last;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    last = options.uri;
    return ResponseBody.fromString(
      jsonEncode({'practices': [], 'skip': 0, 'limit': 20, 'total': 0}),
      200,
      headers: {
        Headers.contentTypeHeader: [Headers.jsonContentType],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}

void main() {
  late _RecordingAdapter adapter;
  late Dio dio;

  setUp(() {
    adapter = _RecordingAdapter();
    dio = Dio(BaseOptions(baseUrl: 'https://api.example.com/api/v1'))
      ..httpClientAdapter = adapter;
  });

  test('a space feed without chant books repeats `types` per type', () async {
    // The API refuses `types=a,b` (422): each type is its own parameter.
    await GroupProfileRemoteDatasource(dio: dio).fetchPracticesJson(
      groupId: 'space-1',
      includeUnfollowed: true,
      language: 'en',
      skip: 0,
      limit: 20,
      types: spaceFeedPracticeTypes,
    );

    final uri = adapter.last!;
    expect(uri.queryParametersAll['types'], ['accumulator', 'series', 'plan']);
    expect(uri.queryParameters['space_id'], 'space-1');
  });

  test('without types the space feed sends none', () async {
    await GroupProfileRemoteDatasource(dio: dio).fetchPracticesJson(
      groupId: 'space-1',
      includeUnfollowed: true,
      language: 'en',
      skip: 0,
      limit: 20,
    );

    expect(adapter.last!.queryParameters.containsKey('types'), isFalse);
  });

  test('one space\'s chant books ask for that space', () async {
    await SpaceChantBooksRemoteDatasource(dio: dio).fetchChantBooks(
      membership: SpaceMembership.all,
      language: 'en',
      skip: 0,
      limit: 100,
      spaceId: 'space-1',
    );

    final uri = adapter.last!;
    expect(uri.queryParameters['types'], 'collection');
    expect(uri.queryParameters['space_id'], 'space-1');
  });
}
