import 'package:dio/dio.dart';
import 'package:flutter_pecha/features/learn/data/datasource/reels_remote_datasource.dart';
import 'package:flutter_pecha/features/learn/domain/entities/reel.dart';

/// Serves a space's reels (`GET /posts?format=REEL&space_id=…`) from
/// [reels], [limit] at a time; none by default, so a space page has no
/// Learn tab. Other reel routes are not served.
class FakeSpaceReelsDatasource extends ReelsRemoteDatasource {
  FakeSpaceReelsDatasource({this.reels = const []}) : super(dio: Dio());

  List<Reel> reels;

  /// When set, requests fail with it: every one, or those from
  /// [failFromSkip] on.
  Object? failWith;
  int failFromSkip = 0;
  final requests = <int>[];
  final translationLanguages = <String?>[];

  @override
  Future<ReelListPage> fetchSpaceReels(
    String spaceId, {
    int skip = 0,
    int limit = 21,
    String? translationLanguage,
  }) async {
    requests.add(skip);
    translationLanguages.add(translationLanguage);
    if (failWith case final error? when skip >= failFromSkip) throw error;
    final page = reels.skip(skip).take(limit).toList();
    return ReelListPage(
      reels: page,
      skip: skip,
      limit: limit,
      received: page.length,
      total: reels.length,
    );
  }

  @override
  Future<void> sendEvents(List<ReelEvent> events) async {}
}
