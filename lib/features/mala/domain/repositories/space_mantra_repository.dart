import 'dart:io';

import 'package:flutter_pecha/core/error/failures.dart';
import 'package:flutter_pecha/features/mala/domain/entities/mala_request.dart';
import 'package:flutter_pecha/features/mala/domain/entities/mala_skin.dart';
import 'package:flutter_pecha/features/mala/domain/entities/space_mala.dart';
import 'package:flutter_pecha/features/mala/domain/entities/space_mala_draft.dart';
import 'package:fpdart/fpdart.dart';

/// What adding a mala gave back. [imageSaved] is false when the mala was
/// created but its image did not upload; the mala is kept then.
typedef SpaceMalaCreated = ({SpaceMala mala, bool imageSaved});

/// Malas a space adds for its members.
abstract class SpaceMantraRepository {
  /// The space's malas, each in [language] where it has it.
  Future<Either<Failure, List<SpaceMala>>> getSpaceMalas(
    String spaceId, {
    required String language,
  });

  /// Creates [draft] in [spaceId], then sets [image] as its picture. A
  /// failed image does not undo the mala; see [SpaceMalaCreated.imageSaved].
  /// [language] names the one language sent when no pronunciation was typed,
  /// and picks the language of the mala returned.
  Future<Either<Failure, SpaceMalaCreated>> createSpaceMala(
    String spaceId,
    SpaceMalaDraft draft, {
    required String language,
    File? image,
  });

  /// Sends [draft] to the WeBuddhist team as a request for [spaceId]. An
  /// [image] is uploaded first as the reference image; if it fails nothing
  /// is sent, so the request never goes out without the picture.
  Future<Either<Failure, MalaRequest>> requestSpaceMala(
    String spaceId,
    SpaceMalaDraft draft, {
    File? image,
  });

  /// The space's requests still waiting for the team, newest first.
  Future<Either<Failure, List<MalaRequest>>> getSpaceMalaRequestsInReview(
    String spaceId,
  );

  /// Bead skins the space added itself.
  Future<Either<Failure, List<MalaSkin>>> getSpaceSkins(String spaceId);
}
