import 'package:flutter_pecha/features/group_profile/domain/entities/group_practice.dart';
import 'package:flutter_pecha/features/group_profile/presentation/providers/group_profile_providers.dart';
import 'package:flutter_pecha/features/reader/data/models/navigation_context.dart';

/// Reader context for one chant of a collection, carrying its siblings so
/// the reader can step through and mark them complete. With [play] the
/// reader starts the chant's first library recording once it has loaded.
NavigationContext groupRecitationCollectionNavigationContext({
  required GroupRecitationCollectionKey key,
  required GroupRecitationCollection collection,
  required GroupRecitationCollectionItem item,
  required GroupRecitationCollectionCompletionState completionState,
  bool play = false,
  String? groupName,
}) {
  final currentIndex = collection.items.indexWhere((i) => i.id == item.id);
  final planTextItems =
      collection.items.map((collectionItem) {
        return PlanTextItem.sourceReference(
          textId: collectionItem.textId,
          title: collectionItem.title,
          language: collectionItem.language,
          subtaskId: collectionItem.id,
          isCompleted: completionState.isCompleted(collectionItem.id),
        );
      }).toList();
  return NavigationContext(
    source: NavigationSource.groupRecitationCollection,
    planTextItems: planTextItems,
    currentTextIndex: currentIndex >= 0 ? currentIndex : 0,
    groupId: key.groupId,
    groupTitle: groupName,
    collectionId: key.collectionId,
    collectionImageUrl: collection.imageUrl,
    language: item.language,
    autoPlay: play,
  );
}
