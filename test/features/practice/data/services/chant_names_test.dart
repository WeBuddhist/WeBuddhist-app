import 'package:flutter_pecha/features/practice/data/models/my_recitation_collection_models.dart';
import 'package:flutter_pecha/features/practice/data/services/chant_names.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../library/library_test_server.dart';

void main() {
  group('ChantNames', () {
    final routes = {
      '/v2/editions/ED1': (_) => jsonBody({'id': 'ED1', 'text_id': 'T1'}),
      '/v2/texts/T1':
          (_) => jsonBody({
            'id': 'T1',
            'title': {'bo': 'ཤེས་རབ་སྙིང་པོ།', 'en': 'Heart Sutra'},
            'language': 'bo',
          }),
    };

    test('names a chant from its edition, as the Chants list does', () async {
      final server = LibraryTestServer(routes);

      final name = await ChantNames(server.repository()).nameOf('ED1');

      expect(name!.title, 'ཤེས་རབ་སྙིང་པོ།');
      expect(name.language, 'bo');
    });

    test('a chant the library does not know has no name', () async {
      final server = LibraryTestServer(routes);

      expect(await ChantNames(server.repository()).nameOf('ED404'), isNull);
      expect(await ChantNames(server.repository()).nameOf('  '), isNull);
    });
  });

  group('chant items without a name', () {
    const item = MyRecitationCollectionItemModel(
      id: 'i1',
      textId: 'ED1',
      displayOrder: 2,
      audio: [
        MyRecitationCollectionItemAudioModel(id: 'a', title: 't', url: 'u'),
      ],
    );

    test('a v2 chant needs its name; a named one does not', () {
      expect(item.needsText, isTrue);
      expect(item.withText(title: 'Heart Sutra').needsText, isFalse);
    });

    test('naming keeps everything else', () {
      final named = item.withText(title: 'Heart Sutra', language: 'bo');
      expect((named.id, named.textId, named.displayOrder), ('i1', 'ED1', 2.0));
      expect(named.audio.single.id, 'a');
      expect((named.title, named.language), ('Heart Sutra', 'bo'));

      const book = MyRecitationCollectionDetailModel(
        id: 'c1',
        name: 'Refuge',
        spaceId: 's1',
        items: [item],
      );
      final withNames = book.withItems([named]);
      expect(withNames.spaceId, 's1');
      expect(withNames.items.single.title, 'Heart Sutra');
    });
  });
}
