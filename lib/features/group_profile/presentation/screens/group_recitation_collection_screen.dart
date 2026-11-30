import 'package:flutter/material.dart';
import 'package:flutter_pecha/features/practice/presentation/providers/space_chant_book_admin_providers.dart';
import 'package:flutter_pecha/features/practice/presentation/screens/my_recitation_collection_screen.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// A space's chant book, on the chant book page: in its admins' view for
/// someone who may edit the space's books, read-only for everyone else.
///
/// [groupId] may be empty (a book opened from a routine): the page then
/// finds the space from the book and reads it, as a member does.
class GroupRecitationCollectionScreen extends ConsumerWidget {
  final String groupId;
  final String collectionId;
  final String? initialTitle;

  const GroupRecitationCollectionScreen({
    super.key,
    required this.groupId,
    required this.collectionId,
    this.initialTitle,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final spaceId = groupId.trim();
    if (spaceId.isEmpty) {
      return MyRecitationCollectionScreen(
        collectionId: collectionId,
        initialTitle: initialTitle,
      );
    }

    final access = ref.watch(spaceChantBookAccessProvider(spaceId));
    // Wait for the rights before loading the book, so an editor's first
    // visit does not flash the member view. A failed check reads as a
    // member.
    if (access.isLoading && !access.hasValue) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    final canEdit = access.valueOrNull?.canEdit ?? false;
    return MyRecitationCollectionScreen(
      // The page differs by view, so a change of rights starts it afresh.
      key: ValueKey(canEdit),
      collectionId: collectionId,
      initialTitle: initialTitle,
      spaceId: spaceId,
      spaceEditor: canEdit,
    );
  }
}
