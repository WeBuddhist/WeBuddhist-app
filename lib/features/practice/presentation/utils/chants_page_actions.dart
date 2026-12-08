import 'package:flutter/material.dart';
import 'package:flutter_pecha/core/error/failures.dart';
import 'package:flutter_pecha/core/extensions/context_ext.dart';
import 'package:flutter_pecha/core/l10n/generated/app_localizations.dart';
import 'package:flutter_pecha/features/auth/presentation/providers/state_providers.dart';
import 'package:flutter_pecha/features/auth/presentation/widgets/login_drawer.dart';
import 'package:flutter_pecha/features/group_profile/presentation/providers/group_profile_providers.dart';
import 'package:flutter_pecha/features/group_profile/presentation/widgets/group_recitation_collection_row.dart';
import 'package:flutter_pecha/features/practice/data/models/chant_book_owner.dart';
import 'package:flutter_pecha/features/practice/data/models/my_recitation_collection_models.dart';
import 'package:flutter_pecha/features/practice/data/models/space_chant_book_admin_models.dart';
import 'package:flutter_pecha/features/practice/domain/entities/chant_book.dart';
import 'package:flutter_pecha/features/practice/domain/entities/space_chant.dart';
import 'package:flutter_pecha/features/practice/presentation/providers/chants_page_providers.dart';
import 'package:flutter_pecha/features/practice/presentation/providers/my_recitation_collections_providers.dart';
import 'package:flutter_pecha/features/practice/presentation/providers/space_chant_book_admin_providers.dart';
import 'package:flutter_pecha/features/practice/presentation/utils/practice_analytics.dart';
import 'package:flutter_pecha/features/practice/presentation/widgets/chants/add_to_chant_book_sheet.dart';
import 'package:flutter_pecha/features/practice/presentation/widgets/chants/chant_options_sheet.dart';
import 'package:flutter_pecha/features/practice/presentation/widgets/chants/upload_recording_sheet.dart';
import 'package:flutter_pecha/features/practice/presentation/widgets/collection_name_dialog.dart';
import 'package:flutter_pecha/features/practice/presentation/widgets/new_collection_dialog.dart';
import 'package:flutter_pecha/features/recitation/data/models/recitation_model.dart';
import 'package:flutter_pecha/shared/domain/validators/collection_name_validator.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

/// Opens a chant book from the Chants page or a See-all screen: the user's
/// own in the my-collection screen, a space's in the space collection
/// screen. Returns once the user comes back.
Future<void> openChantBook(
  BuildContext context,
  WidgetRef ref,
  ChantBook book,
) async {
  final extra = {'title': book.name};
  switch (book.source) {
    case ChantBookSource.personal:
      await context.pushNamed(
        'my-recitation-collection',
        pathParameters: {'collectionId': book.id},
        extra: extra,
      );
      // The book may have been renamed, edited or deleted there.
      if (context.mounted) _invalidateMyChantBooks(ref);
    case ChantBookSource.space:
      final groupId = book.groupId;
      if (groupId != null) {
        // Read before the push: the screen that opened the book may be
        // gone by the time the user comes back.
        final container = ProviderScope.containerOf(context, listen: false);
        await context.pushNamed(
          'home-group-recitation-collection',
          pathParameters: {'groupId': groupId, 'collectionId': book.id},
          extra: extra,
        );
        // Its editors may have renamed, re-covered, unpublished or deleted
        // it there, which only refreshes their own list of the space's
        // books. The space's Practices tab and See all read their own, so
        // read it again; nothing is fetched when neither is open.
        container.invalidate(chantBooksOfSpaceProvider(groupId));
      } else {
        await context.pushNamed(
          'recitation-collection',
          pathParameters: {'collectionId': book.id},
          extra: extra,
        );
      }
  }
}

/// Opens a space chant in the reader the way its chant book screen does,
/// so next / previous step through the book and its recordings come along.
/// With [play] the first recording starts at once.
///
/// Today's completions are not loaded here, so the reader's chant list
/// starts with none ticked; marking one complete still works.
Future<void> openSpaceChant(
  BuildContext context,
  SpaceChant chant, {
  bool play = false,
}) async {
  final item = chant.item;
  final textId = item.textId.trim();
  if (textId.isEmpty || item.id.trim().isEmpty) return;
  final navigationContext = groupRecitationCollectionNavigationContext(
    key: GroupRecitationCollectionKey(
      groupId: chant.collection.groupId,
      collectionId: chant.collection.id,
    ),
    collection: chant.collection,
    item: item,
    completionState: const GroupRecitationCollectionCompletionState(),
    play: play,
    groupName: chant.spaceName,
  );
  await context.push('/reader/$textId', extra: navigationContext);
}

/// Runs the "Chant book +" flow. Guests and expired sessions get the login
/// drawer instead: the collection endpoints need credentials, and these
/// screens are pushed imperatively, so the route guard does not re-run.
Future<void> createChantBook(BuildContext context, WidgetRef ref) async {
  if (!_ensureSignedIn(context, ref, feature: 'chant_book_create')) return;
  try {
    await showNewCollectionDialog(context);
  } finally {
    if (context.mounted) _invalidateMyChantBooks(ref);
  }
}

/// A chant row's ⋮ or long-press: the Add to chant book sheet, then either
/// a new chant book holding [chant] (named after it, renamable first) or
/// [chant] added to one of the user's books. Someone who edits spaces
/// first chooses between that and Add audio, which uploads a recording to
/// one of their spaces. Does nothing for a chant without a text id; guests
/// get the login drawer.
Future<void> addChantToChantBook(
  BuildContext context,
  WidgetRef ref,
  RecitationModel chant,
) async {
  if (chant.textId.trim().isEmpty) return;
  if (!_ensureSignedIn(context, ref, feature: 'chant_book_add_chant')) return;

  // The row can be rebuilt away while the sheets are up or a request runs;
  // the container and messenger outlive it.
  final container = ProviderScope.containerOf(context, listen: false);
  final messenger = ScaffoldMessenger.of(context);

  // Someone who edits spaces first picks between the chant book and a
  // recording of the chant for a space. Their spaces may still be loading
  // on a first visit: wait for them rather than read none.
  final spaces = await _editableSpaces(container);
  if (!context.mounted) return;
  if (spaces.isNotEmpty) {
    final l10n = context.l10n;
    final action = await showChantOptionsSheet<_ChantAction>(
      context,
      title: chant.title,
      options:
          (sheetContext) => [
            ChantSheetOption(
              label: l10n.chant_book_add_to,
              onTap: () => Navigator.of(sheetContext).pop(_ChantAction.book),
            ),
            ChantSheetOption(
              label: l10n.chant_book_add_audio,
              onTap: () => Navigator.of(sheetContext).pop(_ChantAction.audio),
            ),
          ],
    );
    if (action == null || !context.mounted) return;
    if (action == _ChantAction.audio) {
      final uploaded = await pickAndUploadRecording(
        context,
        chantTitle: chant.title,
        destinations: [
          for (final space in spaces)
            RecordingDestination(spaceId: space.id, name: space.name),
        ],
      );
      if (uploaded == null) return;
      messenger.showSnackBar(
        SnackBar(
          content: Text(
            l10n.chant_book_audio_added_to_space(uploaded.destination.name),
          ),
        ),
      );
      return;
    }
  }

  final choice = await showAddToChantBookSheet(context, chant: chant);
  if (choice == null || !context.mounted) return;
  switch (choice) {
    case NewChantBookChoice():
      await _createChantBookWith(context, container, messenger, chant, spaces);
    case ExistingChantBookChoice(:final book):
      await _addToChantBook(context, container, messenger, chant, book);
  }
}

enum _ChantAction { book, audio }

/// The spaces the user can add to, once loaded: listened to while it
/// loads, so the read isn't dropped half-way. None when they can't be read.
Future<List<ManagedSpaceModel>> _editableSpaces(
  ProviderContainer container,
) async {
  final subscription = container.listen(
    editableSpacesProvider.future,
    (_, _) {},
  );
  try {
    final result = await subscription.read();
    return result.getOrElse((_) => const <ManagedSpaceModel>[]);
  } catch (_) {
    return const <ManagedSpaceModel>[];
  } finally {
    subscription.close();
  }
}

/// The New chant book sheet, then the book with [chant] in it. Someone who
/// edits spaces picks where it goes, a space first (it starts as a draft
/// only its editors see) or "Just me", with a name suggested from the
/// chant; the new book is announced with a View that opens it. Anyone else
/// names a book of their own, which lands in My chant books.
Future<void> _createChantBookWith(
  BuildContext context,
  ProviderContainer container,
  ScaffoldMessengerState messenger,
  RecitationModel chant,
  List<ManagedSpaceModel> spaces,
) async {
  final l10n = context.l10n;
  final router = GoRouter.of(context);

  if (spaces.isEmpty) {
    final name = await showCollectionNameSheet(
      context,
      title: l10n.chant_book_new_title,
      actionLabel: l10n.my_recitation_collection_create,
      hintText: l10n.chant_book_name_hint,
    );
    if (name == null) return;
    await _saveChantBook(container, messenger, l10n, name: name, chant: chant);
    return;
  }

  final request = await showNewChantBookSheet(
    context,
    title: l10n.chant_book_new_title,
    actionLabel: l10n.my_recitation_collection_create,
    hintText: l10n.chant_book_name_hint,
    initialName: _suggestedName(l10n, chant),
    destinations: [
      for (final space in spaces)
        ChantBookDestination(
          label: space.name,
          owner: SpaceChantBookOwner(space.id),
        ),
      ChantBookDestination(
        label: l10n.chant_book_just_me,
        owner: ChantBookOwner.me,
      ),
    ],
  );
  if (request == null) return;
  await _saveChantBook(
    container,
    messenger,
    l10n,
    name: request.name,
    chant: chant,
    owner: request.owner,
    router: router,
  );
}

/// "{chant} chant book", cut to fit a name.
String _suggestedName(AppLocalizations l10n, RecitationModel chant) {
  final title = chant.title.trim();
  if (title.isEmpty) return '';
  final suggestion = l10n.chant_book_suggested_name(title);
  return suggestion.length <= CollectionNameValidator.maxLength
      ? suggestion
      : title.substring(
        0,
        title.length.clamp(0, CollectionNameValidator.maxLength),
      );
}

/// Opens a chant book from a View action: a space's on its page (the
/// editable one for its editors), the user's own on theirs.
void _viewChantBook(
  GoRouter router, {
  required String id,
  required String name,
  String? spaceId,
}) {
  if (spaceId != null) {
    router.pushNamed(
      'home-group-recitation-collection',
      pathParameters: {'groupId': spaceId, 'collectionId': id},
      extra: {'title': name},
    );
  } else {
    router.pushNamed(
      'my-recitation-collection',
      pathParameters: {'collectionId': id},
      extra: {'title': name},
    );
  }
}

/// Creates the book named [name] holding [chant] for [owner], or, with
/// [existingCollectionId], adds [chant] to the book an earlier try created.
/// When the book saves but the chant doesn't, the error offers Retry against
/// that same book rather than leaving the user to make another. With
/// [router], a saved book is announced with a View that opens it.
Future<void> _saveChantBook(
  ProviderContainer container,
  ScaffoldMessengerState messenger,
  AppLocalizations l10n, {
  required String name,
  required RecitationModel chant,
  String? existingCollectionId,
  ChantBookOwner owner = ChantBookOwner.me,
  GoRouter? router,
}) async {
  final result = await container
      .read(myRecitationCollectionsRepositoryProvider)
      .createCollectionWithItems(
        name: name,
        imgUrl: '',
        textIds: [chant.textId],
        existingCollectionId: existingCollectionId,
        owner: owner,
      );
  final spaceId = owner is SpaceChantBookOwner ? owner.spaceId : null;
  // Even a partial failure leaves a book on the server to show.
  _invalidateMyChantBooksIn(container);
  if (spaceId != null) _invalidateSpaceChantBooksIn(container, spaceId);
  result.fold(
    (failure) {
      final savedId =
          failure is PartialCollectionCreateFailure
              ? failure.collectionId
              : existingCollectionId;
      messenger.showSnackBar(
        SnackBar(
          content: Text(l10n.something_went_wrong),
          action:
              savedId == null
                  ? null
                  : SnackBarAction(
                    label: l10n.retry,
                    onPressed:
                        () => _saveChantBook(
                          container,
                          messenger,
                          l10n,
                          name: name,
                          chant: chant,
                          existingCollectionId: savedId,
                          owner: owner,
                          router: router,
                        ),
                  ),
        ),
      );
    },
    (collection) {
      // Counted here, on the first success: a failed try never counts the
      // book, and once it succeeds there is no Retry left to count it again.
      container
          .read(practiceAnalyticsProvider)
          .collectionCreated(
            collectionId: collection.id,
            itemCount: 1,
            hasImage: false,
          );
      if (router == null) return;
      messenger.showSnackBar(
        SnackBar(
          content: Text(l10n.chant_book_added_to(collection.name)),
          action: SnackBarAction(
            label: l10n.chant_book_view,
            onPressed:
                () => _viewChantBook(
                  router,
                  id: collection.id,
                  name: collection.name,
                  spaceId: spaceId,
                ),
          ),
        ),
      );
    },
  );
}

/// Adds [chant] to [book], then says so with a View action that opens it.
Future<void> _addToChantBook(
  BuildContext context,
  ProviderContainer container,
  ScaffoldMessengerState messenger,
  RecitationModel chant,
  MyRecitationCollectionModel book,
) async {
  final l10n = context.l10n;
  final router = GoRouter.of(context);
  final result = await container
      .read(myRecitationCollectionsRepositoryProvider)
      .addItemsToCollection(collectionId: book.id, textIds: [chant.textId]);
  final spaceId = book.spaceId;
  if (spaceId != null) {
    container.invalidate(spaceChantBookDetailProvider(book.id));
    _invalidateSpaceChantBooksIn(container, spaceId);
  } else {
    container.invalidate(myRecitationCollectionDetailProvider(book.id));
    _invalidateMyChantBooksIn(container);
  }
  result.fold(
    (_) => messenger.showSnackBar(
      SnackBar(content: Text(l10n.something_went_wrong)),
    ),
    (_) {
      container
          .read(practiceAnalyticsProvider)
          .collectionUpdated(
            collectionId: book.id,
            itemCount: book.itemCount + 1,
            itemsAdded: 1,
            itemsRemoved: 0,
            reordered: false,
            renamed: false,
            imageChanged: false,
          );
      messenger.showSnackBar(
        SnackBar(
          content: Text(l10n.chant_book_added_to(book.name)),
          action: SnackBarAction(
            label: l10n.chant_book_view,
            onPressed:
                () => _viewChantBook(
                  router,
                  id: book.id,
                  name: book.name,
                  spaceId: spaceId,
                ),
          ),
        ),
      );
    },
  );
}

bool _ensureSignedIn(
  BuildContext context,
  WidgetRef ref, {
  required String feature,
}) {
  final auth = ref.read(authProvider);
  if (auth.isGuest || !auth.isLoggedIn) {
    LoginDrawer.show(context, ref, feature: feature);
    return false;
  }
  return true;
}

void _invalidateMyChantBooks(WidgetRef ref) {
  ref.invalidate(myChantBooksProvider);
  ref.invalidate(myChantBooksPagedProvider);
}

void _invalidateMyChantBooksIn(ProviderContainer container) {
  container.invalidate(myChantBooksProvider);
  container.invalidate(myChantBooksPagedProvider);
}

/// A space's book list for its editors, which the drafts on the Chants
/// page and its space books follow.
void _invalidateSpaceChantBooksIn(ProviderContainer container, String spaceId) {
  container.invalidate(spaceChantBooksForEditorsProvider(spaceId));
}
