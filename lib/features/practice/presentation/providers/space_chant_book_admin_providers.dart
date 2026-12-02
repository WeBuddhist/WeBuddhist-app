import 'dart:async';

import 'package:flutter_pecha/core/config/locale/locale_notifier.dart';
import 'package:flutter_pecha/core/di/core_providers.dart';
import 'package:flutter_pecha/core/error/failures.dart';
import 'package:flutter_pecha/features/auth/presentation/providers/state_providers.dart';
import 'package:flutter_pecha/features/group_profile/presentation/providers/group_post_providers.dart';
import 'package:flutter_pecha/features/practice/data/datasource/space_chant_book_admin_remote_datasource.dart';
import 'package:flutter_pecha/features/practice/data/models/my_recitation_collection_models.dart';
import 'package:flutter_pecha/features/practice/data/models/space_chant_book_admin_models.dart';
import 'package:flutter_pecha/features/practice/data/repositories/space_chant_book_admin_repository.dart';
import 'package:flutter_pecha/features/practice/presentation/providers/my_recitation_collections_providers.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:fpdart/fpdart.dart';

final spaceChantBookAdminRepositoryProvider =
    Provider<SpaceChantBookAdminRepository>((ref) {
      return SpaceChantBookAdminRepository(
        remoteDatasource: SpaceChantBookAdminRemoteDatasource(
          dio: ref.watch(dioProvider),
        ),
      );
    });

/// What the signed-in user may do with a space's chant books.
class SpaceChantBookAccess {
  const SpaceChantBookAccess({
    this.canEdit = false,
    this.canChangeVisibility = false,
  });

  /// Create, rename, add and remove chants, offer audio
  /// (`can_create_content`: OWNER, ADMIN, AUTHOR).
  final bool canEdit;

  /// Draft / Only members / Everyone (`has_permission`: OWNER, ADMIN).
  final bool canChangeVisibility;

  static const none = SpaceChantBookAccess();
}

/// The user's chant book rights in a space, from
/// `GET /users/me/permission/{spaceId}` (stored first, then refreshed).
/// [SpaceChantBookAccess.none] for guests, on errors, and for a user with
/// no linked author, whom the API refuses every space write.
final spaceChantBookAccessProvider = Provider.autoDispose
    .family<AsyncValue<SpaceChantBookAccess>, String>((ref, spaceId) {
      return ref.watch(groupMyPermissionProvider(spaceId)).whenData((p) {
        if (p == null) return SpaceChantBookAccess.none;
        return SpaceChantBookAccess(
          canEdit: p.canCreateContent,
          canChangeVisibility: p.hasPermission,
        );
      });
    });

/// How long [editableSpacesProvider] keeps a list it read.
const Duration editableSpacesCacheTime = Duration(minutes: 5);

/// The spaces the user can add chant books to, for Add to chant book, New
/// chant book and the drafts on the Chants page. Empty for guests and for
/// users who edit no space. A list read is kept [editableSpacesCacheTime],
/// so opening the sheet or the page again does not ask again.
final editableSpacesProvider =
    FutureProvider.autoDispose<Either<Failure, List<ManagedSpaceModel>>>((
      ref,
    ) async {
      final signedIn = ref.watch(
        authProvider.select((auth) => auth.isLoggedIn && !auth.isGuest),
      );
      if (!signedIn) return const Right(<ManagedSpaceModel>[]);
      final language = ref.watch(contentLanguageProvider);

      final link = ref.keepAlive();
      Timer? timer;
      ref.onDispose(() => timer?.cancel());
      final result = await ref
          .read(spaceChantBookAdminRepositoryProvider)
          .getEditableSpaces(language: language);
      if (result.isRight()) {
        timer = Timer(editableSpacesCacheTime, link.close);
      } else {
        link.close();
      }
      return result;
    });

/// A space's own chant books in its editors' view (drafts included),
/// newest first, for Add to chant book and the Chants page's drafts.
final spaceChantBooksForEditorsProvider = FutureProvider.autoDispose
    .family<Either<Failure, List<MyRecitationCollectionModel>>, String>((
      ref,
      spaceId,
    ) {
      return ref
          .watch(myRecitationCollectionsRepositoryProvider)
          .getSpaceCollections(spaceId);
    });

/// A space's recordings, newest first, all pages (up to
/// [maxSpaceAudioPages] of 100), for a chant's Audio sheet.
final spaceAudioLibraryProvider = FutureProvider.autoDispose
    .family<Either<Failure, List<SpaceAudioAssetModel>>, String>((
      ref,
      spaceId,
    ) async {
      final repository = ref.watch(spaceChantBookAdminRepositoryProvider);
      final assets = <SpaceAudioAssetModel>[];
      for (var i = 0; i < maxSpaceAudioPages; i++) {
        final page = await repository.getAudio(
          spaceId: spaceId,
          skip: assets.length,
          limit: SpaceChantBookAdminRemoteDatasource.maxAudioPageSize,
        );
        final failure = page.fold((f) => f, (_) => null);
        if (failure != null) {
          return assets.isEmpty ? Left(failure) : Right(assets);
        }
        final read = page.getOrElse((_) => throw StateError('unreachable'));
        assets.addAll(read.assets);
        if (!read.hasMore || read.assets.isEmpty) break;
      }
      return Right(assets);
    });

/// The most pages [spaceAudioLibraryProvider] reads, so a server that
/// misreports `total` can't loop.
const int maxSpaceAudioPages = 10;
