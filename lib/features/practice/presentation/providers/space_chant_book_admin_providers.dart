import 'package:flutter_pecha/core/config/locale/locale_notifier.dart';
import 'package:flutter_pecha/core/di/core_providers.dart';
import 'package:flutter_pecha/core/error/failures.dart';
import 'package:flutter_pecha/features/auth/presentation/providers/state_providers.dart';
import 'package:flutter_pecha/features/group_profile/presentation/providers/group_post_providers.dart';
import 'package:flutter_pecha/features/practice/data/datasource/space_chant_book_admin_remote_datasource.dart';
import 'package:flutter_pecha/features/practice/data/models/space_chant_book_admin_models.dart';
import 'package:flutter_pecha/features/practice/data/repositories/space_chant_book_admin_repository.dart';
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

/// The spaces the user can add chant books to, for Add to chant book and
/// New chant book. Empty for guests.
final editableSpacesProvider =
    FutureProvider.autoDispose<Either<Failure, List<ManagedSpaceModel>>>((ref) {
      final auth = ref.watch(authProvider);
      if (auth.isGuest || !auth.isLoggedIn) {
        return const Right(<ManagedSpaceModel>[]);
      }
      return ref
          .watch(spaceChantBookAdminRepositoryProvider)
          .getEditableSpaces(language: ref.watch(contentLanguageProvider));
    });
