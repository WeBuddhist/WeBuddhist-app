import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter_pecha/features/learn/data/datasource/reels_remote_datasource.dart';
import 'package:flutter_pecha/features/learn/domain/entities/reel.dart';
import 'package:flutter_pecha/features/learn/presentation/providers/reels_providers.dart';
import 'package:flutter_test/flutter_test.dart';

Reel _reel(String id) => Reel(
  id: id,
  type: ReelType.carousel,
  space: const ReelSpace(id: 's', name: 'S'),
  caption: '',
  language: 'EN',
  images: const [ReelImage(url: 'https://x/1.webp')],
  counts: const ReelCounts(),
  viewer: const ReelViewer(),
);

/// Serves [pages] in order, keyed by the cursor that asks for them.
class _FakeDatasource extends ReelsRemoteDatasource {
  _FakeDatasource(this.pages) : super(dio: Dio());

  final Map<String?, ReelFeedPage> pages;
  final requests = <String?>[];

  /// The `start_post_id` of each request, in order.
  final starts = <String?>[];
  Object? failWith;

  /// When set, a request for this cursor waits for it.
  Completer<void>? hold;
  String? holdCursor;

  @override
  Future<ReelFeedPage> fetchFeed({
    required ReelFeedTab tab,
    String? cursor,
    int limit = 10,
    String? startPostId,
    List<String>? languages,
    String? translationLanguage,
  }) async {
    requests.add(cursor);
    starts.add(startPostId);
    if (cursor == holdCursor) await hold?.future;
    if (failWith case final error?) throw error;
    return pages[cursor]!;
  }
}

ReelFeedNotifier _notifier(
  _FakeDatasource ds, {
  ReelFeedTab tab = ReelFeedTab.forYou,
}) =>
    ReelFeedNotifier(tab: tab, datasource: ds, translationLanguage: () => 'en');

void main() {
  test('loads, pages when three are left, and shows a repeat once', () async {
    final ds = _FakeDatasource({
      null: ReelFeedPage(
        reels: [for (var i = 0; i < 5; i++) _reel('r$i')],
        nextCursor: 'c1',
      ),
      'c1': ReelFeedPage(reels: [_reel('r4'), _reel('r5')]),
    });
    final feed = _notifier(ds);

    await feed.ensureLoaded();
    expect(feed.state.hasLoaded, isTrue);
    expect(feed.state.reels, hasLength(5));

    feed.setCurrentIndex(1); // 4 left: no request yet
    expect(ds.requests, [null]);

    feed.setCurrentIndex(2); // 3 left: next page
    await Future<void>.delayed(Duration.zero);
    expect(ds.requests, [null, 'c1']);
    expect(feed.state.reels.map((r) => r.id), [
      'r0',
      'r1',
      'r2',
      'r3',
      'r4',
      'r5',
    ]);
    expect(feed.state.hasMore, isFalse);
  });

  test('a failed first load leaves an error to retry', () async {
    final ds = _FakeDatasource({})..failWith = Exception('offline');
    final feed = _notifier(ds);
    await feed.ensureLoaded();
    expect(feed.state.hasLoaded, isTrue);
    expect(feed.state.reels, isEmpty);
    expect(feed.state.error, isNotNull);
  });

  test('a failed next page is marked so it can be retried', () async {
    final ds = _FakeDatasource({
      null: ReelFeedPage(reels: [_reel('a')], nextCursor: 'p2'),
      'p2': ReelFeedPage(reels: [_reel('b')]),
    });
    final feed = _notifier(ds);
    await feed.ensureLoaded();

    ds.failWith = Exception('offline');
    await feed.loadMore();
    expect(feed.state.loadMoreFailed, isTrue);
    expect(feed.state.isLoadingMore, isFalse);
    expect(feed.state.hasMore, isTrue);

    ds.failWith = null;
    await feed.loadMore();
    expect(feed.state.loadMoreFailed, isFalse);
    expect(feed.state.reels.map((r) => r.id), ['a', 'b']);
  });

  test('a page that adds nothing is followed by the next one', () async {
    final ds = _FakeDatasource({
      null: ReelFeedPage(reels: [_reel('a'), _reel('b')], nextCursor: 'c1'),
      // Only repeats, but the server has more.
      'c1': ReelFeedPage(reels: [_reel('a'), _reel('b')], nextCursor: 'c2'),
      'c2': ReelFeedPage(reels: [_reel('c')]),
    });
    final feed = _notifier(ds);
    await feed.ensureLoaded();

    // A quick swipe to the loading page while c1 is on its way: no later
    // page change would ask for c2.
    feed.setCurrentIndex(1);
    feed.setCurrentIndex(2);
    await pumpEventQueue();

    expect(ds.requests, [null, 'c1', 'c2']);
    expect(feed.state.reels.map((r) => r.id), ['a', 'b', 'c']);
    expect(feed.state.isLoadingMore, isFalse);
    expect(feed.state.hasMore, isFalse);
  });

  test('pages that keep adding nothing stop with a retry', () async {
    const limit = ReelFeedNotifier.maxEmptyPages;
    final ds = _FakeDatasource({
      null: ReelFeedPage(reels: [_reel('a')], nextCursor: 'c0'),
      for (var i = 0; i <= limit; i++)
        'c$i': ReelFeedPage(reels: [_reel('a')], nextCursor: 'c${i + 1}'),
      'c${limit + 1}': ReelFeedPage(reels: [_reel('b')]),
    });
    final feed = _notifier(ds);
    await feed.ensureLoaded();

    await feed.loadMore();
    expect(ds.requests.length, 1 + limit);
    expect(feed.state.isLoadingMore, isFalse);
    expect(feed.state.loadMoreFailed, isTrue);
    expect(feed.state.hasMore, isTrue);

    // The retry goes on from where it stopped, not from the start.
    await feed.loadMore();
    expect(ds.requests.last, 'c${limit + 1}');
    expect(feed.state.reels.map((r) => r.id), ['a', 'b']);
    expect(feed.state.loadMoreFailed, isFalse);
  });

  test(
    'an empty first page is followed before the feed is called empty',
    () async {
      final ds = _FakeDatasource({
        // Nothing the app can show (reels the parser skipped), but more to come.
        null: const ReelFeedPage(reels: [], nextCursor: 'c1'),
        'c1': const ReelFeedPage(reels: [], nextCursor: 'c2'),
        'c2': ReelFeedPage(reels: [_reel('a')], nextCursor: 'c3'),
      });
      final feed = _notifier(ds);

      await feed.ensureLoaded();

      expect(ds.requests, [null, 'c1', 'c2']);
      expect(feed.state.reels.map((r) => r.id), ['a']);
      expect(feed.state.nextCursor, 'c3');
      expect(feed.state.hasLoaded, isTrue);
    },
  );

  test('first pages that stay empty stop after a few tries', () async {
    const limit = ReelFeedNotifier.maxEmptyPages;
    final ds = _FakeDatasource({
      null: const ReelFeedPage(reels: [], nextCursor: 'c1'),
      for (var i = 1; i <= limit; i++)
        'c$i': ReelFeedPage(reels: const [], nextCursor: 'c${i + 1}'),
    });
    final feed = _notifier(ds);

    await feed.ensureLoaded();

    expect(ds.requests.length, limit);
    expect(feed.state.reels, isEmpty);
    expect(feed.state.hasLoaded, isTrue);
  });

  test('removing and restoring a reel keeps its place', () async {
    final ds = _FakeDatasource({
      null: ReelFeedPage(reels: [_reel('a'), _reel('b'), _reel('c')]),
    });
    final feed = _notifier(ds);
    await feed.ensureLoaded();

    final b = feed.state.reels[1];
    final at = feed.removeReel('b');
    expect(at, 1);
    expect(feed.state.reels.map((r) => r.id), ['a', 'c']);

    feed.restoreReel(b, at);
    expect(feed.state.reels.map((r) => r.id), ['a', 'b', 'c']);
  });

  test('updateReel changes only that reel', () async {
    final ds = _FakeDatasource({
      null: ReelFeedPage(reels: [_reel('a'), _reel('b')]),
    });
    final feed = _notifier(ds);
    await feed.ensureLoaded();
    feed.updateReel(
      'b',
      (r) => r.copyWith(viewer: r.viewer.copyWith(liked: true)),
    );
    expect(feed.state.reels[0].viewer.liked, isFalse);
    expect(feed.state.reels[1].viewer.liked, isTrue);
  });

  test('a page asked for before a refresh is dropped', () async {
    final ds =
        _FakeDatasource({
            null: ReelFeedPage(
              reels: [for (var i = 0; i < 4; i++) _reel('r$i')],
              nextCursor: 'old',
            ),
            'old': ReelFeedPage(reels: [_reel('stale')], nextCursor: 'old2'),
          })
          ..hold = Completer<void>()
          ..holdCursor = 'old';
    final feed = _notifier(ds);
    await feed.ensureLoaded();

    final more = feed.loadMore();
    await feed.refresh();
    ds.hold!.complete();
    await more;

    expect(feed.state.reels.map((r) => r.id), ['r0', 'r1', 'r2', 'r3']);
    expect(feed.state.nextCursor, 'old');
    expect(feed.state.isLoadingMore, isFalse);
  });

  test('removing a reel above the one on screen keeps it on screen', () async {
    final ds = _FakeDatasource({
      null: ReelFeedPage(
        reels: [for (final id in 'abcde'.split('')) _reel(id)],
      ),
    });
    final feed = _notifier(ds);
    await feed.ensureLoaded();
    feed.setCurrentIndex(3); // 'd'

    final b = feed.state.reels[1];
    final at = feed.removeReel('b');
    expect(feed.state.reels[feed.state.currentIndex].id, 'd');

    feed.restoreReel(b, at);
    expect(feed.state.reels[feed.state.currentIndex].id, 'd');
  });

  group('a new viewer (sign-in or sign-out)', () {
    _FakeDatasource fiveReels() => _FakeDatasource({
      null: ReelFeedPage(
        reels: [for (final id in 'abcde'.split('')) _reel(id)],
      ),
    });

    test('For you starts over on the reel that was on screen', () async {
      final ds = fiveReels();
      final feed = _notifier(ds);
      await feed.ensureLoaded();
      feed.setCurrentIndex(2); // 'c'

      feed.restartForViewer();
      expect(feed.state.hasLoaded, isFalse);
      expect(feed.state.reels, isEmpty);

      await feed.ensureLoaded();
      expect(ds.starts, [null, 'c']);
      expect(feed.state.currentIndex, 0);

      // Only that once: a later refresh is an ordinary new session.
      await feed.refresh();
      expect(ds.starts.last, isNull);
    });

    test('a second account change before the reload keeps the reel', () async {
      final ds = fiveReels();
      final feed = _notifier(ds);
      await feed.ensureLoaded();
      feed.setCurrentIndex(3); // 'd'

      // Sign-in changes the account in steps; the reload the first step
      // started is still out when the second arrives.
      feed.restartForViewer();
      ds
        ..hold = Completer<void>()
        ..holdCursor = null;
      final first = feed.ensureLoaded();
      feed.restartForViewer();
      ds.hold!.complete();
      await first;
      expect(
        feed.state.hasLoaded,
        isFalse,
        reason: 'the old reload is dropped',
      );

      await feed.ensureLoaded();
      expect(ds.starts, [null, 'd', 'd']);
      expect(feed.state.reels, hasLength(5));
    });

    test('a failed reload still opens on that reel when retried', () async {
      final ds = fiveReels();
      final feed = _notifier(ds);
      await feed.ensureLoaded();
      feed.setCurrentIndex(1); // 'b'

      feed.restartForViewer();
      ds.failWith = Exception('offline');
      await feed.ensureLoaded();
      expect(feed.state.error, isNotNull);

      ds.failWith = null;
      await feed.refresh();
      expect(ds.starts, [null, 'b', 'b']);
    });

    test('Following starts over from the top', () async {
      final ds = fiveReels();
      final feed = _notifier(ds, tab: ReelFeedTab.following);
      await feed.ensureLoaded();
      feed.setCurrentIndex(2);

      feed.restartForViewer();
      await feed.ensureLoaded();
      expect(ds.starts, [null, null]);
    });
  });
}
