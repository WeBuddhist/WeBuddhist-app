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
  });
}
