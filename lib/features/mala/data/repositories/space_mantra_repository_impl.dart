import 'dart:io';

import 'package:flutter_pecha/core/error/exception_mapper.dart';
import 'package:flutter_pecha/core/error/exceptions.dart';
import 'package:flutter_pecha/core/error/failures.dart';
import 'package:flutter_pecha/core/utils/app_logger.dart';
import 'package:flutter_pecha/features/mala/data/datasources/space_mantra_remote_datasource.dart';
import 'package:flutter_pecha/features/mala/data/models/mala_request_model.dart';
import 'package:flutter_pecha/features/mala/data/models/space_mantra_model.dart';
import 'package:flutter_pecha/features/mala/domain/entities/mala_request.dart';
import 'package:flutter_pecha/features/mala/domain/entities/mala_skin.dart';
import 'package:flutter_pecha/features/mala/domain/entities/space_mala.dart';
import 'package:flutter_pecha/features/mala/domain/entities/space_mala_draft.dart';
import 'package:flutter_pecha/features/mala/domain/repositories/space_mantra_repository.dart';
import 'package:fpdart/fpdart.dart';

final _logger = AppLogger('SpaceMantraRepository');

class SpaceMantraRepositoryImpl implements SpaceMantraRepository {
  SpaceMantraRepositoryImpl({required this.datasource});

  final SpaceMantraRemoteDatasource datasource;

  @override
  Future<Either<Failure, List<SpaceMala>>> getSpaceMalas(
    String spaceId, {
    required String language,
  }) async {
    try {
      // The space's list comes with the platform's mantras in it; those
      // aren't the space's own, so take them out. One after the other, so a
      // failure reaches the mapper as itself (a 403 stays an
      // AuthorizationFailure); the platform list is cached anyway.
      final models = await datasource.list(spaceId);
      if (models.isEmpty) return const Right([]);
      final platformIds = await datasource.platformIds();
      return Right([
        for (final model in models)
          if (!platformIds.contains(model.id))
            if (model.toEntity(language) case final mala?) mala,
      ]);
    } catch (e) {
      return Left(ExceptionMapper.map(e, context: 'getSpaceMalas'));
    }
  }

  @override
  Future<Either<Failure, SpaceMalaCreated>> createSpaceMala(
    String spaceId,
    SpaceMalaDraft draft, {
    required String language,
    File? image,
  }) async {
    final SpaceMantraModel created;
    try {
      created = await datasource.create(
        buildCreateSpaceMantraBody(
          spaceId: spaceId,
          draft: draft,
          fallbackLanguage: language,
        ),
      );
    } catch (e) {
      return Left(ExceptionMapper.map(e, context: 'createSpaceMala'));
    }

    final mala = created.toEntity(language);
    if (mala == null) {
      return Left(
        ExceptionMapper.map(
          const ServerException('Created mantra has no language'),
          context: 'createSpaceMala',
        ),
      );
    }
    if (image == null) return Right((mala: mala, imageSaved: true));

    try {
      final key = await datasource.uploadImage(mala.id, image);
      await datasource.setDeityImage(mala.id, key);
      return Right((mala: mala, imageSaved: true));
    } catch (e, stack) {
      _logger.error('Image for space mantra ${mala.id} failed', e, stack);
      return Right((mala: mala, imageSaved: false));
    }
  }

  @override
  Future<Either<Failure, MalaRequest>> requestSpaceMala(
    String spaceId,
    SpaceMalaDraft draft, {
    File? image,
  }) async {
    try {
      final imageKey =
          image == null
              ? null
              : await datasource.uploadRequestImage(spaceId, image);
      final model = await datasource.createRequest(
        spaceId,
        buildMalaRequestBody(draft: draft, backgroundImageKey: imageKey),
      );
      return Right(model.toEntity());
    } catch (e) {
      return Left(ExceptionMapper.map(e, context: 'requestSpaceMala'));
    }
  }

  @override
  Future<Either<Failure, List<MalaRequest>>> getSpaceMalaRequestsInReview(
    String spaceId,
  ) async {
    try {
      final models = await datasource.listRequests(
        spaceId,
        status: 'IN_REVIEW',
      );
      return Right([
        for (final model in models)
          if (model.id.isNotEmpty) model.toEntity(),
      ]);
    } catch (e) {
      return Left(
        ExceptionMapper.map(e, context: 'getSpaceMalaRequestsInReview'),
      );
    }
  }

  @override
  Future<Either<Failure, List<MalaSkin>>> getSpaceSkins(String spaceId) async {
    try {
      return Right(await datasource.skins(spaceId));
    } catch (e) {
      return Left(ExceptionMapper.map(e, context: 'getSpaceSkins'));
    }
  }
}
