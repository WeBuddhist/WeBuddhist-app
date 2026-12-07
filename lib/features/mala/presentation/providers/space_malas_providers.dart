import 'package:flutter_pecha/core/config/locale/locale_notifier.dart';
import 'package:flutter_pecha/core/di/core_providers.dart';
import 'package:flutter_pecha/core/error/failures.dart';
import 'package:flutter_pecha/features/mala/data/datasources/space_mantra_remote_datasource.dart';
import 'package:flutter_pecha/features/mala/data/repositories/space_mantra_repository_impl.dart';
import 'package:flutter_pecha/features/mala/domain/entities/mala_request.dart';
import 'package:flutter_pecha/features/mala/domain/entities/mala_skin.dart';
import 'package:flutter_pecha/features/mala/domain/entities/space_mala.dart';
import 'package:flutter_pecha/features/mala/domain/repositories/space_mantra_repository.dart';
import 'package:flutter_pecha/features/mala/presentation/providers/mala_appearance_provider.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:fpdart/fpdart.dart';

final spaceMantraRepositoryProvider = Provider<SpaceMantraRepository>((ref) {
  return SpaceMantraRepositoryImpl(
    datasource: SpaceMantraRemoteDatasource(dio: ref.watch(dioProvider)),
  );
});

/// The malas the space [spaceId] added, in the content language. Shown in
/// the space's Practices tab; refreshed after an admin adds one.
final spaceMalasProvider = FutureProvider.autoDispose
    .family<Either<Failure, List<SpaceMala>>, String>((ref, spaceId) {
      final language = ref.watch(contentLanguageProvider);
      return ref
          .watch(spaceMantraRepositoryProvider)
          .getSpaceMalas(spaceId, language: language);
    });

/// The space's mala requests still in the team's review, shown to its admins
/// as "In review" tiles next to its malas (Figma: "Only space admins see it
/// until it's live"). Refreshed after a request is sent.
final spaceMalaRequestsInReviewProvider = FutureProvider.autoDispose
    .family<Either<Failure, List<MalaRequest>>, String>((ref, spaceId) {
      return ref
          .watch(spaceMantraRepositoryProvider)
          .getSpaceMalaRequestsInReview(spaceId);
    });

/// Bead skins offered when adding a mala to the space [spaceId]: the
/// space's own first, then the platform's. The space's own are only a
/// bonus, so the platform list still shows when they fail to load; a
/// failed platform list fails the whole.
final spaceMalaSkinsProvider = FutureProvider.autoDispose
    .family<List<MalaSkin>, String>((ref, spaceId) async {
      final ownFuture = ref
          .watch(spaceMantraRepositoryProvider)
          .getSpaceSkins(spaceId);
      final platform = await ref.watch(malaSkinsProvider.future);
      final own = (await ownFuture).getOrElse((_) => const []);
      final seen = <String>{};
      return [
        for (final skin in [...own, ...platform])
          if (seen.add(skin.id)) skin,
      ];
    });
