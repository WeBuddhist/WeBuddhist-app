import 'package:dio/dio.dart';
import 'package:flutter_pecha/features/learn/data/datasource/reels_remote_datasource.dart';
import 'package:flutter_pecha/features/learn/domain/entities/reel.dart';

/// Serves a space's reels (`GET /posts?format=REEL&space_id=…`) from
/// [reels], [limit] at a time; none by default, so a space page has no
/// Learn tab. Other reel routes are not served.
class FakeSpaceReelsDatasource extends ReelsRemoteDatasource {
  FakeSpaceReelsDatasource({this.reels = const []}) : super(dio: Dio());

  List<Reel> reels;

  /// When set, every request fails with it.
  Object? failWith;
  final requests = <int>[];

  @override
  Future<ReelListPage> fetchSpaceReels(
    String spaceId, {
    int skip = 0,
    int limit = 21,
  }) async {
    requests.add(skip);
    if (failWith case final error?) throw error;
    final page = reels.skip(skip).take(limit).toList();
    return ReelListPage(
      reels: page,
      skip: skip,
      received: page.length,
      total: reels.length,
    );
  }

  @override
  Future<void> sendEvents(List<ReelEvent> events) async {}
}
