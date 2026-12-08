import 'package:flutter_pecha/features/library/data/datasource/library_remote_datasource.dart';
import 'package:flutter_pecha/features/library/data/models/library_license.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../library_test_server.dart';

void main() {
  late LibraryTestServer server;
  late LibraryRemoteDatasource datasource;

  setUp(() {
    server = LibraryTestServer({
      '/v2/texts': (_) => jsonBody(pageJson([textJson('t1')])),
      '/v2/segments/s1/related':
          (_) => jsonBody(
            pageJson([
              segmentJson('r1', '1', const [], textId: 't2', editionId: 'e2'),
            ]),
          ),
    });
    datasource = LibraryRemoteDatasource(dio: server.dio());
  });

  test('only cc0 and public texts are allowed', () {
    expect(LibraryLicense.allowed, ['cc0', 'public']);
  });

  test('text listing asks for allowed licenses as repeated keys', () async {
    await datasource.fetchTexts(tagGroups: ['TAG', 'TI,PA'], language: 'en');

    final uri = server.requests.single;
    expect(uri.queryParametersAll['license'], ['cc0', 'public']);
    // The tag filter is unchanged alongside it.
    expect(uri.queryParametersAll['tag_id'], ['TAG', 'TI,PA']);
    expect(uri.queryParameters['language'], 'en');
  });

  test('related segments ask for allowed licenses as repeated keys', () async {
    final page = await datasource.fetchRelatedSegments(
      's1',
      limit: 20,
      offset: 40,
    );

    final uri = server.requests.single;
    expect(uri.queryParametersAll['license'], ['cc0', 'public']);
    expect(uri.queryParameters['limit'], '20');
    expect(uri.queryParameters['offset'], '40');
    expect(page.items.single.id, 'r1');
  });
}
