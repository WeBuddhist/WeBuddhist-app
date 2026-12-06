import 'dart:async';

import 'package:flutter_pecha/core/analytics/share_analytics.dart';
import 'package:flutter_pecha/core/services/share_count/share_count_service.dart';
import 'package:flutter_pecha/core/services/share_count/share_counts_provider.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

class _Service extends Fake implements ShareCountService {
  final fetches = <Completer<int?>>[];
  final tracks = <Completer<int?>>[];

  @override
  Future<int?> fetchCount(ShareSurface surface, String contentId) {
    fetches.add(Completer());
    return fetches.last.future;
  }

  @override
  Future<int?> trackShare(
    ShareSurface surface,
    String contentId, {
    String? format,
    String? channel,
  }) {
    tracks.add(Completer());
    return tracks.last.future;
  }
}

void main() {
  late _Service service;
  late ShareCountsNotifier counts;

  setUp(() {
    service = _Service();
    counts = ShareCountsNotifier(() => service);
  });

  // ignore: invalid_use_of_protected_member
  int? shown() => counts.state[(ShareSurface.post, 'p')];
  Future<void> share({int? base}) =>
      counts.recordShare(ShareSurface.post, 'p', base: base);
  Future<void> load() => counts.load(ShareSurface.post, 'p');

  test('a share shows at once, then takes the server count', () async {
    final done = share(base: 3);
    expect(shown(), 4);
    service.tracks.single.complete(9);
    await done;
    expect(shown(), 9);
  });

  test('an uncounted repeat goes back down', () async {
    final done = share(base: 3);
    service.tracks.single.complete(3);
    await done;
    expect(shown(), 3);
  });

  test('a failed share is undone and the count read again', () async {
    final done = share(base: 3);
    service.tracks.single.complete(null);
    await pumpEventQueue();
    expect(shown(), 3);
    service.fetches.single.complete(null);
    await done;
    expect(shown(), 3);
  });

  test('a share before the count is known shows no made-up number', () async {
    final loading = load();
    final done = share();
    expect(shown(), isNull);
    service.tracks.single.complete(8);
    await done;
    expect(shown(), 8);
    service.fetches.single.complete(7);
    await loading;
    expect(shown(), 8);
  });

  test('a read that started before a share is ignored', () async {
    final loading = load();
    final done = share(base: 2);
    service.fetches.single.complete(50);
    await loading;
    expect(shown(), 3);
    service.tracks.single.complete(3);
    await done;
    expect(shown(), 3);
  });

  test('overlapping shares that both fail leave nothing behind', () async {
    final first = share(base: 2);
    final second = share(base: 2);
    expect(shown(), 4);
    service.tracks.single.complete(null);
    await pumpEventQueue();
    service.tracks.last.complete(null);
    await pumpEventQueue();
    for (final f in service.fetches) {
      f.complete(null);
    }
    await Future.wait([first, second]);
    expect(shown(), 2);
  });

  test('shares of one item go out one at a time', () async {
    final seen = <int?>[];
    counts.addListener((_) => seen.add(shown()), fireImmediately: false);
    final first = share(base: 3);
    // A refreshed base that already includes the first share.
    final second = share(base: 4);
    expect(service.tracks, hasLength(1));
    service.tracks[0].complete(4);
    await pumpEventQueue();
    expect(service.tracks, hasLength(2));
    service.tracks[1].complete(5);
    await Future.wait([first, second]);
    expect(seen, [4, 5]);
  });

  test('a share of another item does not wait', () {
    share(base: 1);
    counts.recordShare(ShareSurface.post, 'other', base: 1);
    expect(service.tracks, hasLength(2));
  });

  test('reads in flight are shared, until a share begins', () async {
    final loads = [load(), load()];
    expect(service.fetches, hasLength(1));
    share(base: 1);
    loads.add(load());
    expect(service.fetches, hasLength(2));
    for (final f in service.fetches) {
      f.complete(1);
    }
    await Future.wait(loads);
    load();
    expect(service.fetches, hasLength(3));
  });

  void observe(int count) => counts.observe(ShareSurface.post, [('p', count)]);

  test('a fetched count is shared and never lowers a newer one', () {
    observe(7);
    expect(shown(), 7);
    observe(3);
    expect(shown(), 7);
    observe(0);
    expect(shown(), 7);
  });

  test('a fetched count is not added to a pending share', () async {
    final done = share(base: 3);
    // May already include the share in flight.
    observe(4);
    expect(shown(), 4);
    service.tracks.single.complete(4);
    await done;
    expect(shown(), 4);
    observe(9);
    expect(shown(), 9);
  });

  test('a count fetched during a failed share is kept', () async {
    final first = share(base: 3);
    final second = share();
    observe(9);
    observe(8);
    service.tracks[0].complete(null);
    await pumpEventQueue();
    // The second share is still pending.
    expect(shown(), 4);
    service.tracks[1].complete(null);
    await pumpEventQueue();
    expect(shown(), 9);
    for (final f in service.fetches) {
      f.complete(null);
    }
    await Future.wait([first, second]);
    expect(shown(), 9);
  });

  test('one list updates every item in a single change', () {
    var changes = 0;
    counts.addListener((_) => changes++, fireImmediately: false);
    counts.observe(ShareSurface.post, [('p', 1), ('q', 2), ('r', 0)]);
    expect(changes, 1);
    counts.observe(ShareSurface.post, [('p', 1), ('q', 2)]);
    expect(changes, 1);
  });

  test('a list feeds its first and later items without a build error', () async {
    final provider = StateNotifierProvider<StateController<int>, int>((ref) {
      final notifier = StateController(3);
      shareListCounts(
        ref,
        notifier,
        ShareSurface.post,
        (count) => [('p', count)],
      );
      return notifier;
    });
    final container = ProviderContainer();
    addTearDown(container.dispose);
    int? known() =>
        container.read(shareCountsProvider)[(ShareSurface.post, 'p')];

    container.read(provider);
    await pumpEventQueue();
    expect(known(), 3);
    container.read(provider.notifier).state = 7;
    await pumpEventQueue();
    expect(known(), 7);
  });

  test('a reply after dispose is dropped', () async {
    final done = share(base: 1);
    counts.dispose();
    service.tracks.single.complete(2);
    await done;
  });
}
