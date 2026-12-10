import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_pecha/core/network/interceptors/retry_interceptor.dart';
import 'package:flutter_pecha/core/config/api_config.dart';
import 'package:flutter_pecha/features/connect/data/models/connect_post_comment_model.dart';
import 'package:flutter_pecha/features/connect/domain/entities/connect_post_comment.dart';
import 'package:flutter_pecha/features/learn/data/models/reel_model.dart';
import 'package:flutter_pecha/features/learn/domain/entities/reel.dart';

/// The Learn tab's reel routes (v2, WeBuddhist-Backend RFC #1313).
///
/// Errors surface as the [DioException] the shared interceptors raise, whose
/// `error` holds the typed `AppException`; callers map them with
/// `ExceptionMapper`.
class ReelsRemoteDatasource {
  ReelsRemoteDatasource({required this.dio});

  final Dio dio;

  static const _noCache = {'no_cache': true};

  /// For POSTs that would repeat their effect if replayed after a lost
  /// reply (a second comment, share, report or batch of view events).
  static final _noRetry = Options(extra: {RetryInterceptor.noRetryKey: true});

  /// `GET /feed/reels`. Omit [cursor] for the first page; [startPostId] puts
  /// that reel first (deep links, For you only). [languages] limits the feed
  /// to reels in those languages.
  Future<ReelFeedPage> fetchFeed({
    required ReelFeedTab tab,
    String? cursor,
    int limit = 10,
    String? startPostId,
    List<String>? languages,
    String? translationLanguage,
  }) async {
    final response = await dio.get<Map<String, dynamic>>(
      ApiConfig.reelsFeedV2Path,
      queryParameters: {
        'tab': tab.apiValue,
        'limit': limit,
        if (cursor != null) 'cursor': cursor,
        if (startPostId != null && cursor == null) 'start_post_id': startPostId,
        if (languages != null && languages.isNotEmpty)
          'languages': languages.join(','),
        if (translationLanguage != null)
          'translation_language': translationLanguage,
      },
      options: Options(extra: _noCache),
    );
    return ReelModel.pageFromJson(response.data ?? const {});
  }

  /// `GET /posts/{id}`: one reel, for deep links.
  Future<Reel?> fetchReel(String reelId) async {
    final response = await dio.get<Map<String, dynamic>>(
      '${ApiConfig.postsV2Path}/$reelId',
      options: Options(extra: _noCache),
    );
    final data = response.data;
    return data == null ? null : ReelModel.fromJson(data);
  }

  Future<void> like(String reelId) =>
      dio.post<void>('${ApiConfig.postsV2Path}/$reelId/likes');

  Future<void> unlike(String reelId) =>
      dio.delete<void>('${ApiConfig.postsV2Path}/$reelId/likes');

  Future<void> save(String reelId) =>
      dio.put<void>('${ApiConfig.postsV2Path}/$reelId/saved');

  Future<void> unsave(String reelId) =>
      dio.delete<void>('${ApiConfig.postsV2Path}/$reelId/saved');

  /// Records a share and returns the link to send (`url`), or null when the
  /// server gave none.
  Future<String?> share(String reelId, {String? channel}) async {
    final response = await dio.post<Map<String, dynamic>>(
      '${ApiConfig.postsV2Path}/$reelId/shares',
      data: {
        if (channel != null) 'channel': channel,
        if (_platform case final platform?) 'platform': platform,
      },
      options: _noRetry,
    );
    final url = response.data?['url'];
    return url is String && url.isNotEmpty ? url : null;
  }

  Future<void> markNotInterested(String reelId) =>
      dio.put<void>('${ApiConfig.postsV2Path}/$reelId/not-interested');

  Future<void> undoNotInterested(String reelId) =>
      dio.delete<void>('${ApiConfig.postsV2Path}/$reelId/not-interested');

  /// [reason] is a `GroupPostReportReason` wire value (`SPAM`, `OTHER`, …).
  Future<void> report(String reelId, {required String reason, String? note}) =>
      dio.post<void>(
        '${ApiConfig.postsV2Path}/$reelId/reports',
        data: {'reason': reason, if (note != null) 'description': note},
        options: _noRetry,
      );

  Future<ConnectPostCommentsPage> fetchComments(
    String reelId, {
    int skip = 0,
    int limit = 20,
  }) async {
    final response = await dio.get<Map<String, dynamic>>(
      '${ApiConfig.postsV2Path}/$reelId/comments',
      queryParameters: {'skip': skip, 'limit': limit},
      options: Options(extra: _noCache),
    );
    return ConnectPostCommentsPageModel.fromJson(
      response.data ?? const {},
    ).toEntity();
  }

  Future<ConnectPostComment> addComment(String reelId, String text) async {
    final response = await dio.post<Map<String, dynamic>>(
      '${ApiConfig.postsV2Path}/$reelId/comments',
      data: {'text': text},
      options: _noRetry,
    );
    return ConnectPostCommentModel.fromJson(
      response.data ?? const {},
    ).toEntity();
  }

  Future<void> deleteComment(String commentId) =>
      dio.delete<void>('${ApiConfig.commentsV2Path}/$commentId');

  /// `POST /posts/events`: at most 100 events a batch; sign-in optional.
  Future<void> sendEvents(List<ReelEvent> events) => dio.post<void>(
    '${ApiConfig.postsV2Path}/events',
    data: {
      'events': [for (final event in events) event.toJson()],
    },
    options: _noRetry,
  );

  Future<void> joinSpace(String spaceId) =>
      dio.post<void>('${ApiConfig.spacesV2Path}/$spaceId/join');

  /// The backend's `SharePlatform` values; null (not sent) anywhere else.
  static String? get _platform {
    if (kIsWeb) return 'web';
    return switch (defaultTargetPlatform) {
      TargetPlatform.iOS => 'ios',
      TargetPlatform.android => 'android',
      _ => null,
    };
  }
}
