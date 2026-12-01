import 'package:flutter_pecha/features/group_profile/data/models/group_practice_model.dart';
import 'package:flutter_pecha/features/group_profile/domain/entities/group_practice.dart';
import 'package:flutter_pecha/features/group_profile/presentation/providers/group_profile_providers.dart';
import 'package:flutter_pecha/features/group_profile/presentation/widgets/group_recitation_collection_row.dart';
import 'package:flutter_pecha/features/reader/data/models/navigation_context.dart';
import 'package:flutter_test/flutter_test.dart';

GroupRecitationCollectionItem _item(String id, {String? textId}) =>
    GroupRecitationCollectionItem(
      id: id,
      textId: textId ?? 'edition-$id',
      title: 'Chant $id',
      language: 'bo',
      type: '',
      displayOrder: 0,
    );

void main() {
  group('groupRecitationCollectionNavigationContext', () {
    final collection = GroupRecitationCollection(
      id: 'c',
      groupId: 'g',
      name: 'Morning',
      imageUrl: 'https://cdn/cover.jpg',
      items: [_item('a'), _item('b')],
    );
    const key = GroupRecitationCollectionKey(groupId: 'g', collectionId: 'c');

    test('play asks the reader to start the first recording', () {
      final context = groupRecitationCollectionNavigationContext(
        key: key,
        collection: collection,
        item: collection.items[1],
        completionState: const GroupRecitationCollectionCompletionState(),
        play: true,
        groupName: 'Sangha',
      );

      expect(context.source, NavigationSource.groupRecitationCollection);
      expect(context.autoPlay, isTrue);
      expect(context.playsChantRecordings, isTrue);
      expect(context.currentTextIndex, 1);
      expect(context.planTextItems!.map((i) => i.textId), [
        'edition-a',
        'edition-b',
      ]);
      expect(context.groupTitle, 'Sangha');
      expect(context.collectionImageUrl, 'https://cdn/cover.jpg');
    });

    test('opening a chant without play does not autoplay', () {
      final context = groupRecitationCollectionNavigationContext(
        key: key,
        collection: collection,
        item: collection.items.first,
        completionState: const GroupRecitationCollectionCompletionState(),
      );
      expect(context.autoPlay, isFalse);
    });

    test('each chant carries the recordings its book offers', () {
      final withAudio = GroupRecitationCollection(
        id: 'c',
        groupId: 'g',
        name: 'Morning',
        items: [
          const GroupRecitationCollectionItem(
            id: 'a',
            textId: 'edition-a',
            title: 'Chant a',
            language: 'bo',
            type: '',
            displayOrder: 0,
            audio: [
              GroupRecitationCollectionItemAudio(
                id: 'x2',
                title: 'Nuns',
                url: 'https://s3/x2.mp3',
              ),
              GroupRecitationCollectionItemAudio(
                id: 'x1',
                title: 'Monks',
                url: 'https://s3/x1.mp3',
              ),
            ],
          ),
          _item('b'),
        ],
      );

      final context = groupRecitationCollectionNavigationContext(
        key: key,
        collection: withAudio,
        item: withAudio.items.first,
        completionState: const GroupRecitationCollectionCompletionState(),
      );

      expect(context.bookAudio.keys, ['a']);
      expect(context.currentBookAudio.map((t) => (t.id, t.url)), [
        ('x2', 'https://s3/x2.mp3'),
        ('x1', 'https://s3/x1.mp3'),
      ]);
    });
  });

  test('a space chant reads its recordings, default first', () {
    final item =
        GroupRecitationCollectionItemModel.fromJson({
          'id': 'i1',
          'text_id': 't1',
          'title': 'Refuge',
          'display_order': 0,
          'audio': [
            {
              'id': 'x2',
              'title': 'Nuns chanting',
              'reciter_name': ' Ani Choying ',
              'asset_url': 'https://s3/x2.mp3',
            },
            {'id': 'x1', 'title': 'Monks', 'asset_url': 'https://s3/x1.mp3'},
            {'id': 'x0', 'title': 'No link', 'asset_url': null},
          ],
        }).toEntity();

    expect(item.audio.map((a) => (a.id, a.title)), [
      ('x2', 'Ani Choying'),
      ('x1', 'Monks'),
    ]);
  });
}
