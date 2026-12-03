import 'dart:async';
import 'dart:math' as math;

import 'package:flutter_pecha/core/analytics/share_analytics.dart';
import 'package:flutter_pecha/core/services/share_count/share_count_service.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

typedef ShareCountKey = (ShareSurface surface, String contentId);

/// Share counts learned this session, shared by every place an item shows.
///
/// Kept apart from the items themselves: screens hold their own copies of a
/// post, and syncing one of those back would undo a newer count.
class ShareCountsNotifier extends StateNotifier<Map<ShareCountKey, int>> {
  ShareCountsNotifier(this._readService) : super(const {});

  final ShareCountService Function() _readService;

  /// Highest count known from the server, per item. Counts never fall there.
  final _confirmed = <ShareCountKey, int>{};

  /// Shares not yet answered, sent or waiting their turn.
  final _pending = <ShareCountKey, int>{};

  /// Highest count fetched while a share was pending; confirmed once none is.
  final _held = <ShareCountKey, int>{};

  /// Bumped on every share so a read that started earlier is ignored.
  final _shareSeq = <ShareCountKey, int>{};

  /// The latest share per item. The next one waits for it, so a reply never
  /// includes a share still counted in [_pending].
  final _lastShare = <ShareCountKey, Future<void>>{};

  /// The read in flight per item and the share it started after.
  final _loading = <ShareCountKey, (int?, Future<void>)>{};

  /// Reads the count from the server; a failure keeps the current one.
  /// Joins a read already in flight unless a share has begun since.
  Future<void> load(ShareSurface surface, String contentId) {
    if (contentId.isEmpty) return Future.value();
    final key = (surface, contentId);
    final seq = _shareSeq[key];
    final running = _loading[key];
    if (running != null && running.$1 == seq) return running.$2;

    late final Future<void> read;
    read = _read(key, seq).whenComplete(() {
      if (identical(_loading[key]?.$2, read)) _loading.remove(key);
    });
    _loading[key] = (seq, read);
    return read;
  }

  Future<void> _read(ShareCountKey key, int? seq) async {
    final (surface, contentId) = key;
    final count = await _readService().fetchCount(surface, contentId);
    if (!mounted || count == null) return;
    if (seq != _shareSeq[key] || _pending.containsKey(key)) return;
    _confirm(key, count);
    _publish(key);
  }

  /// Records a confirmed share. Shown at once when the current count is
  /// known, from [base] (the item's own count) or earlier; undone if the
  /// request fails.
  Future<void> recordShare(
    ShareSurface surface,
    String contentId, {
    int? base,
    String? format,
    String? channel,
  }) {
    if (contentId.isEmpty) return Future.value();
    final key = (surface, contentId);
    // While a share is pending, a fresh base may already include it.
    final isFirst = !_pending.containsKey(key);
    if (base != null && (isFirst || !_confirmed.containsKey(key))) {
      _confirm(key, base);
    }
    _shareSeq[key] = (_shareSeq[key] ?? 0) + 1;
    _pending[key] = (_pending[key] ?? 0) + 1;
    _publish(key);

    late final Future<void> share;
    share = _send(
      key,
      after: _lastShare[key],
      format: format,
      channel: channel,
    ).whenComplete(() {
      if (identical(_lastShare[key], share)) _lastShare.remove(key);
    });
    _lastShare[key] = share;
    return share;
  }

  Future<void> _send(
    ShareCountKey key, {
    Future<void>? after,
    String? format,
    String? channel,
  }) async {
    if (after != null) await after;
    if (!mounted) return;
    final (surface, contentId) = key;
    final count = await _readService().trackShare(
      surface,
      contentId,
      format: format,
      channel: channel,
    );
    if (!mounted) return;
    final left = _pending[key]! - 1;
    left == 0 ? _pending.remove(key) : _pending[key] = left;
    if (count != null) _confirm(key, count);
    final held = left == 0 ? _held.remove(key) : null;
    if (held != null) _confirm(key, held);
    _publish(key);
    // Unknown, or a timeout the server may still have counted.
    // Not awaited, so a slow read does not hold up the next share.
    if (count == null) unawaited(load(surface, contentId));
  }

  /// Takes in counts that came with fetched items. One with a share pending
  /// is held until it settles: its count may already include that share.
  void observe(ShareSurface surface, Iterable<(String, int)> counts) {
    if (!mounted) return;
    final changed = <ShareCountKey, int>{};
    for (final (contentId, count) in counts) {
      final key = (surface, contentId);
      if (contentId.isEmpty || count <= 0) continue;
      if (_pending.containsKey(key)) {
        _held[key] = math.max(_held[key] ?? 0, count);
        continue;
      }
      _confirm(key, count);
      final confirmed = _confirmed[key]!;
      if (state[key] != confirmed) changed[key] = confirmed;
    }
    if (changed.isNotEmpty) state = {...state, ...changed};
  }

  void _confirm(ShareCountKey key, int count) {
    _confirmed[key] = math.max(_confirmed[key] ?? 0, count);
  }

  void _publish(ShareCountKey key) {
    final confirmed = _confirmed[key];
    if (confirmed == null) return;
    final shown = confirmed + (_pending[key] ?? 0);
    if (state[key] != shown) state = {...state, key: shown};
  }
}

final shareCountsProvider =
    StateNotifierProvider<ShareCountsNotifier, Map<ShareCountKey, int>>(
      (ref) => ShareCountsNotifier(() => ref.read(shareCountServiceProvider)),
    );

/// Feeds the counts in a list's items to [shareCountsProvider], so other
/// copies of an item show the newest one too.
void shareListCounts<S>(
  Ref ref,
  StateNotifier<S> list,
  ShareSurface surface,
  Iterable<(String, int)> Function(S state) countsOf,
) {
  final counts = ref.read(shareCountsProvider.notifier);
  ref.onDispose(
    list.addListener(
      // Deferred: a provider must not change another while it builds.
      (state) =>
          scheduleMicrotask(() => counts.observe(surface, countsOf(state))),
    ),
  );
}

/// The count to draw for an item, or null when it is 0 or unknown.
/// [base] is the count the item itself came with.
int? watchShareCount(
  WidgetRef ref,
  ShareSurface surface,
  String contentId, {
  int base = 0,
}) {
  final known = ref.watch(
    shareCountsProvider.select((counts) => counts[(surface, contentId)]),
  );
  final count = math.max(base, known ?? 0);
  return count > 0 ? count : null;
}
