import 'package:flutter_pecha/features/group_profile/domain/entities/group_practice.dart';
import 'package:flutter_pecha/features/group_profile/presentation/providers/group_profile_providers.dart';
import 'package:flutter_pecha/features/reader/data/models/navigation_context.dart';

/// Reader context for one chant of a collection, carrying its siblings so
/// the reader can step through and mark them complete, and the recordings
/// the space offers for each chant. With [play] the reader starts the
/// chant's default voice, or its first library recording when the book
/// offers none.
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
    bookAudio: {
      for (final collectionItem in collection.items)
        if (collectionItem.audio.isNotEmpty)
          collectionItem.id: [
            for (final audio in collectionItem.audio)
              ChantAudioTrack(id: audio.id, title: audio.title, url: audio.url),
          ],
    },
    currentTextIndex: currentIndex >= 0 ? currentIndex : 0,
    groupId: key.groupId,
    groupTitle: groupName,
    collectionId: key.collectionId,
    collectionImageUrl: collection.imageUrl,
    language: item.language,
    autoPlay: play,
  );
}
