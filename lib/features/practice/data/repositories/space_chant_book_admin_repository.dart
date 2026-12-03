import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter_pecha/core/error/exception_mapper.dart';
import 'package:flutter_pecha/core/error/failures.dart';
import 'package:flutter_pecha/features/practice/data/datasource/space_chant_book_admin_remote_datasource.dart';
import 'package:flutter_pecha/features/practice/data/models/space_chant_book_admin_models.dart';
import 'package:fpdart/fpdart.dart';

/// A recording was not deleted because chants still offer it.
class SpaceAudioInUseFailure extends Failure {
  const SpaceAudioInUseFailure(super.message, {required this.usages});

  final List<SpaceAudioAssetUsageModel> usages;

  @override
  List<Object> get props => [message, usages];
}

class SpaceChantBookAdminRepository {
  SpaceChantBookAdminRepository({required this.remoteDatasource});

  final SpaceChantBookAdminRemoteDatasource remoteDatasource;

  /// The spaces the user can add chant books to: those where their role
  /// may create content (OWNER, ADMIN, AUTHOR), in the API's order (most
  /// recently updated first). Read [pageSize] at a time, stopping after
  /// [maxPages] so a server that misreports `total` can't loop. None for a
  /// user with no Studio author, whom the API answers with a 401.
  Future<Either<Failure, List<ManagedSpaceModel>>> getEditableSpaces({
    required String language,
    int pageSize = 100,
    int maxPages = 10,
  }) async {
    try {
      final spaces = <ManagedSpaceModel>[];
      var read = 0;
      for (var i = 0; i < maxPages; i++) {
        final page = await remoteDatasource.fetchManagedSpaces(
          language: language,
          skip: read,
          limit: pageSize,
        );
        read += page.spaces.length;
        spaces.addAll(page.spaces.where((space) => space.canCreateContent));
        if (page.spaces.isEmpty || read >= page.total) break;
      }
      return Right(spaces);
    } catch (e) {
      final failure = ExceptionMapper.map(e, context: 'Failed to load spaces');
      final isUnauthorized =
          failure is AuthenticationFailure ||
          (e is DioException && e.response?.statusCode == 401);
      if (isUnauthorized) return const Right(<ManagedSpaceModel>[]);
      return Left(failure);
    }
  }

  Future<Either<Failure, SpaceAudioAssetsPageModel>> getAudio({
    required String spaceId,
    int skip = 0,
    int limit = 50,
    String? search,
  }) async {
    try {
      return Right(
        await remoteDatasource.fetchAudio(
          spaceId: spaceId,
          skip: skip,
          limit: limit,
          search: search,
        ),
      );
    } catch (e) {
      return Left(ExceptionMapper.map(e, context: 'Failed to load recordings'));
    }
  }

  Future<Either<Failure, SpaceAudioAssetModel>> uploadAudio({
    required String spaceId,
    required File file,
    String? title,
    int? durationMs,
    void Function(int sent, int total)? onSendProgress,
    CancelToken? cancelToken,
  }) async {
    try {
      return Right(
        await remoteDatasource.uploadAudio(
          spaceId: spaceId,
          file: file,
          title: title,
          durationMs: durationMs,
          onSendProgress: onSendProgress,
          cancelToken: cancelToken,
        ),
      );
    } catch (e) {
      return Left(
        ExceptionMapper.map(e, context: 'Failed to upload the recording'),
      );
    }
  }

  Future<Either<Failure, SpaceAudioAssetModel>> renameAudio({
    required String spaceId,
    required String assetId,
    required String title,
  }) async {
    try {
      return Right(
        await remoteDatasource.renameAudio(
          spaceId: spaceId,
          assetId: assetId,
          title: title,
        ),
      );
    } catch (e) {
      return Left(
        ExceptionMapper.map(e, context: 'Failed to rename the recording'),
      );
    }
  }

  /// [SpaceAudioInUseFailure] when chants still offer it and [force] is
  /// false.
  Future<Either<Failure, void>> deleteAudio({
    required String spaceId,
    required String assetId,
    bool force = false,
  }) async {
    try {
      await remoteDatasource.deleteAudio(
        spaceId: spaceId,
        assetId: assetId,
        force: force,
      );
      return const Right(null);
    } on SpaceAudioAssetInUseException catch (e) {
      return Left(
        SpaceAudioInUseFailure(
          'The recording is still offered by chants',
          usages: e.usages,
        ),
      );
    } catch (e) {
      return Left(
        ExceptionMapper.map(e, context: 'Failed to delete the recording'),
      );
    }
  }
}
