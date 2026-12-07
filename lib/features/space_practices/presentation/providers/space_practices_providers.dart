import 'package:flutter_pecha/core/config/locale/locale_notifier.dart';
import 'package:flutter_pecha/core/di/core_providers.dart';
import 'package:flutter_pecha/features/connect/presentation/providers/connect_unified_feed_providers.dart';
import 'package:flutter_pecha/features/group_profile/presentation/providers/group_accumulator_providers.dart';
import 'package:flutter_pecha/features/group_profile/presentation/providers/group_post_providers.dart';
import 'package:flutter_pecha/features/group_profile/presentation/providers/group_profile_providers.dart';
import 'package:flutter_pecha/features/mala/data/models/accumulator_model.dart';
import 'package:flutter_pecha/features/mala/presentation/providers/mala_providers.dart';
import 'package:flutter_pecha/features/mala/presentation/providers/space_mantra_providers.dart';
import 'package:flutter_pecha/features/space_practices/data/space_practices_remote_datasource.dart';
import 'package:flutter_pecha/features/space_practices/domain/space_accumulator_models.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// After a space's accumulator or chant book is added, changed or deleted:
/// its Practices tab, and the other lists already on screen that show it -
/// the Connect feeds, the space's accumulator list and the mala screen's
/// space mantras - so a deleted practice doesn't linger there and 404 when
/// tapped. [changedAccumulatorId] also reloads an open accumulator page;
/// leave it out after a delete, where that read would only 404.
///
/// Only providers that already exist are touched: reading a disposed
/// autoDispose one would create it and fetch for nothing.
void refreshSpacePracticeLists(
  WidgetRef ref,
  String spaceId, {
  String? changedAccumulatorId,
}) {
  refreshGroupPractices(ref, spaceId);
  for (final feed in [
    myUnifiedConnectFeedProvider,
    discoverUnifiedConnectFeedProvider,
  ]) {
    if (ref.exists(feed)) ref.read(feed.notifier).refresh();
  }
  final accumulators = groupAccumulatorsProvider(spaceId);
  if (ref.exists(accumulators)) ref.invalidate(accumulators);
  if (ref.exists(joinedSpaceMantrasProvider)) {
    ref.invalidate(joinedSpaceMantrasProvider);
  }
  if (changedAccumulatorId != null) {
    final detail = groupAccumulatorDetailProvider(changedAccumulatorId);
    if (ref.exists(detail)) ref.invalidate(detail);
  }
}

final spacePracticesRemoteDatasourceProvider =
    Provider<SpacePracticesRemoteDatasource>((ref) {
      return SpacePracticesRemoteDatasource(dio: ref.watch(dioProvider));
    });

/// Whether the user may add, edit and delete the space's practices: the
/// space's OWNER, ADMIN or AUTHOR, as the backend checks for writes. False
/// while the rights load and for everyone else.
final canManageSpacePracticesProvider = Provider.autoDispose
    .family<bool, String>((ref, spaceId) {
      return ref
              .watch(groupMyPermissionProvider(spaceId))
              .valueOrNull
              ?.canCreateContent ??
          false;
    });

/// Whether the user may edit and delete the space's accumulators: its OWNER
/// or ADMIN, or a super admin. The backend refuses an AUTHOR here, though
/// an AUTHOR may create one (and edit or delete chant books).
final canEditSpaceAccumulatorsProvider = Provider.autoDispose
    .family<bool, String>((ref, spaceId) {
      final permission =
          ref.watch(groupMyPermissionProvider(spaceId)).valueOrNull;
      if (permission == null) return false;
      return permission.isGroupAdmin || permission.isSuperAdmin;
    });

/// The accumulator as its admins edit it, read fresh each time the form
/// opens.
final spaceAccumulatorForEditProvider = FutureProvider.autoDispose
    .family<SpaceAccumulatorDetail, String>((ref, accumulatorId) {
      return ref
          .watch(spacePracticesRemoteDatasourceProvider)
          .fetchAccumulatorForEdit(accumulatorId);
    });

/// The mantras a space accumulator can use: the shared library and the
/// space's own.
final spaceMantrasProvider = FutureProvider.autoDispose
    .family<List<SpaceMantraOption>, String>((ref, spaceId) {
      return ref
          .watch(spacePracticesRemoteDatasourceProvider)
          .fetchSpaceMantras(
            spaceId,
            language: ref.watch(contentLanguageProvider),
          );
    });

/// The public presets an accumulator can link to (`GET /accumulations`
/// with `owner_type=platform`), text-linked ones included: a preset may
/// carry a mantra, a text, or both. Every tradition's, as Studio lists
/// them, not only the admin's own: a space's tradition can differ, and a
/// stored preset outside the admin's traditions must still show its name.
final spaceAccumulatorPresetsProvider =
    FutureProvider.autoDispose<List<PresetAccumulatorModel>>((ref) {
      return ref
          .watch(malaRemoteDataSourceProvider)
          .fetchPresets(
            language: ref.watch(contentLanguageProvider),
            includeRecitations: true,
            allTraditions: true,
          );
    });

/// A preset's name in [language], else English, else any, else its
/// mantra's title.
String presetDisplayName(PresetAccumulatorModel preset, String language) {
  String? named(String code) {
    for (final entry in preset.metadata) {
      if (entry.language.toLowerCase() == code &&
          entry.name.trim().isNotEmpty) {
        return entry.name.trim();
      }
    }
    return null;
  }

  final any =
      preset.metadata
          .map((entry) => entry.name.trim())
          .where((name) => name.isNotEmpty)
          .firstOrNull;
  return named(language.toLowerCase()) ??
      named('en') ??
      any ??
      preset.mantra?.title ??
      '';
}
