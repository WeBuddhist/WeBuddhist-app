import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter_pecha/core/analytics/share_analytics.dart';
import 'package:flutter_pecha/core/services/share_count/share_count_service.dart';
import 'package:flutter_pecha/features/learn/data/datasource/reels_remote_datasource.dart';
import 'package:flutter_pecha/features/learn/domain/entities/reel.dart';
import 'package:flutter_pecha/features/learn/presentation/providers/reel_actions.dart';
import 'package:flutter_pecha/features/learn/presentation/providers/reels_providers.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

const _reel = Reel(
  id: 'r1',
  type: ReelType.carousel,
  space: ReelSpace(id: 's', name: 'S'),
  caption: '',
  language: 'EN',
  images: [ReelImage(url: 'https://x/1.webp')],
  counts: ReelCounts(shares: 3),
  viewer: ReelViewer(),
);

class _Feed extends ReelsRemoteDatasource {
  _Feed() : super(dio: Dio());

  @override
  Future<ReelFeedPage> fetchFeed({
    required ReelFeedTab tab,
    String? cursor,
    int limit = 10,
    String? startPostId,
    List<String>? languages,
    String? translationLanguage,
  }) async => const ReelFeedPage(reels: [_reel]);
}

/// Records what is sent to `POST /share/track` and answers when told to.
class _ShareCounts extends Fake implements ShareCountService {
  final tracked = <(ShareSurface, String, String?, String?)>[];
  final reply = Completer<int?>();

  @override
  Future<int?> trackShare(
    ShareSurface surface,
    String contentId, {
    String? format,
    String? channel,
  }) {
    tracked.add((surface, contentId, format, channel));
    return reply.future;
  }

  @override
  Future<int?> fetchCount(ShareSurface surface, String contentId) async => null;
}

void main() {
  test(
    'a used share is tracked as a post share and shown on the rail',
    () async {
      final remote = _Feed();
      final shares = _ShareCounts();
      final container = ProviderContainer(
        overrides: [
          reelsRemoteDatasourceProvider.overrideWithValue(remote),
          shareCountServiceProvider.overrideWithValue(shares),
          reelFeedProvider.overrideWith(
            (ref, tab) => ReelFeedNotifier(
              tab: tab,
              datasource: remote,
              translationLanguage: () => 'en',
            ),
          ),
        ],
      );
      addTearDown(container.dispose);
      const forYou = ReelFeedTab.forYou;
      await container.read(reelFeedProvider(forYou).notifier).ensureLoaded();
      int onRail() =>
          container.read(reelFeedProvider(forYou)).reels.single.counts.shares;

      container
          .read(reelActionsProvider)
          .recordShare(_reel, channel: 'whatsapp');

      // The same counter a post's share adds to; shown before the reply.
      expect(shares.tracked, [(ShareSurface.post, 'r1', 'link', 'whatsapp')]);
      expect(onRail(), 4);

      // Then the server's own count, which may include other people's shares.
      shares.reply.complete(7);
      await pumpEventQueue();
      expect(onRail(), 7);
    },
  );
}
