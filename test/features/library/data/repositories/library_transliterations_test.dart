import 'package:dio/dio.dart';
import 'package:flutter_pecha/features/library/data/models/library_edition.dart';
import 'package:flutter_pecha/features/library/data/models/library_text.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../library_test_server.dart';

/// Root `root`: three verses, the second a yig-chung instruction the
/// publisher gave no phonetics for. `en` renders it; `fr` has gone stale
/// and still names a verse the root no longer has.
const _rootContent = 'ཀཀཀཁཁཁགགག';
const _enContent = 'ka ka|ga ga|old';

Map<String, dynamic> _edition(
  String id, {
  String type = 'critical',
  String? script,
  String? phoneticsFor,
  String? of,
  bool stale = false,
  List<String> transliterations = const [],
}) => {
  'id': id,
  'text_id': 't1',
  'type': type,
  'script': script,
  'phonetics_for': phoneticsFor,
  'source': 'https://kagyumonlam.org',
  'transliteration_of': of == null ? null : {'edition_id': of, 'stale': stale},
  'transliterations': transliterations,
};

String _slice(String content, Uri uri) {
  final runes = content.runes.toList();
  return String.fromCharCodes(
    runes,
    int.parse(uri.queryParameters['span_start']!),
    int.parse(uri.queryParameters['span_end']!),
  );
}

Map<String, ResponseBody Function(Uri)> _routes() => {
  '/v2/texts/t1':
      (_) => jsonBody({
        'id': 't1',
        'title': {'bo': 'སྨོན་ལམ།'},
        'language': 'bo',
        // The library lists a text's transliterations first.
        'editions': ['fr', 'en', 'root'],
        'transliterations': ['fr', 'en'],
      }),
  '/v2/editions/root':
      (_) => jsonBody(_edition('root', transliterations: ['fr', 'en'])),
  '/v2/editions/en':
      (_) => jsonBody(
        _edition(
          'en',
          type: 'transliteration',
          script: 'Latn',
          phoneticsFor: 'english',
          of: 'root',
        ),
      ),
  '/v2/editions/plain': (_) => jsonBody(_edition('plain')),
  '/v2/editions/root/transliterations':
      (_) => jsonBody([
        _edition(
          'en',
          type: 'transliteration',
          script: 'Latn',
          phoneticsFor: 'english',
          of: 'root',
        ),
        _edition(
          'fr',
          type: 'transliteration',
          script: 'Latn',
          phoneticsFor: 'french',
          of: 'root',
          stale: true,
        ),
      ]),
  '/v2/editions/root/segmentation/segments':
      (_) => jsonBody(
        pageJson([
          segmentJson('r1', '1-1', [
            [0, 3],
          ]),
          segmentJson('r2', '1-2', [
            [3, 6],
          ]),
          segmentJson('r3', '1-3', [
            [6, 9],
          ]),
        ]),
      ),
  '/v2/editions/en/segmentation/segments':
      (_) => jsonBody(
        pageJson([
          segmentJson('e1', '1-1', [
            [0, 2],
            [3, 5],
          ]),
          segmentJson('e3', '1-3', [
            [6, 11],
          ]),
          // A verse the root has since lost.
          segmentJson('e9', '1-9', [
            [12, 15],
          ]),
        ]),
      ),
  '/v2/editions/root/content': (uri) => jsonBody(_slice(_rootContent, uri)),
  '/v2/editions/en/content': (uri) => jsonBody(_slice(_enContent, uri)),
};

void main() {
  group('library models', () {
    test('a text\'s transliterations are not among its editions', () {
      final text = LibraryText.fromJson({
        'id': 't1',
        'title': {'bo': 'སྨོན་ལམ།'},
        'language': 'bo',
        'editions': ['fr', 'en', 'root'],
        'transliterations': ['fr', 'en'],
      });
      expect(text.editions, ['root']);
      expect(text.transliterations, ['fr', 'en']);
      // The edition the chant list opens is the Tibetan, not the phonetics.
      expect(text.primaryEditionId, 'root');
    });

    test('a library without the field lists every edition as before', () {
      final text = LibraryText.fromJson({
        'id': 't1',
        'title': {'bo': 'སྨོན་ལམ།'},
        'language': 'bo',
        'editions': ['a', 'b'],
      });
      expect(text.editions, ['a', 'b']);
      expect(text.transliterations, isEmpty);
    });

    test('an edition says what it transliterates and for whom', () {
      final edition = LibraryEdition.fromJson(
        _edition(
          'fr',
          type: 'transliteration',
          script: 'Latn',
          phoneticsFor: 'french',
          of: 'root',
          stale: true,
        ),
      );
      expect(edition.isTransliteration, isTrue);
      expect(edition.script, 'Latn');
      expect(edition.phoneticsFor, 'french');
      expect(edition.transliterationOf!.editionId, 'root');
      expect(edition.transliterationOf!.stale, isTrue);

      final root = LibraryEdition.fromJson(
        _edition('root', transliterations: ['fr', 'en']),
      );
      expect(root.isTransliteration, isFalse);
      expect(root.transliterations, ['fr', 'en']);
    });
  });

  group('LibraryRepository transliterations', () {
    test('a text id opens the Tibetan edition, not its phonetics', () async {
      final repository = LibraryTestServer(_routes()).repository();
      expect((await repository.resolveEdition('t1')).id, 'root');
    });

    test('a transliteration opened by its id opens what it renders', () async {
      final repository = LibraryTestServer(_routes()).repository();
      expect((await repository.resolveEdition('en')).id, 'root');
    });

    test('an edition with none costs no request', () async {
      final server = LibraryTestServer(_routes());
      final repository = server.repository();

      expect(await repository.getTransliterations('plain'), isEmpty);
      expect(server.count('/v2/editions/plain/transliterations'), 0);
    });

    test('lists an edition\'s transliterations once', () async {
      final server = LibraryTestServer(_routes());
      final repository = server.repository();

      final listed = await repository.getTransliterations('root');
      await repository.getTransliterations('root');

      expect([for (final t in listed) t.id], ['en', 'fr']);
      expect(listed.last.transliterationOf!.stale, isTrue);
      expect(server.count('/v2/editions/root/transliterations'), 1);
    });

    test('matches lines to verses by reference', () async {
      final repository = LibraryTestServer(_routes()).repository();

      final lines = await repository.getTransliterationLines('root', 'en');

      expect(lines, {
        // Two lines of one verse stay two lines.
        'r1': 'ka<br>ka',
        'r3': 'ga ga',
      });
      // The instruction has no phonetics, and the verse the root lost is
      // left out.
      expect(lines.containsKey('r2'), isFalse);
    });

    test('keeps the lines for the next verse that asks', () async {
      final server = LibraryTestServer(_routes());
      final repository = server.repository();

      await repository.getTransliterationLines('root', 'en');
      await repository.getTransliterationLines('root', 'en');

      expect(server.count('/v2/editions/en/content'), 1);
      expect(server.count('/v2/editions/en/segmentation/segments'), 1);
    });
  });
}
