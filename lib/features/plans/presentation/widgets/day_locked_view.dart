import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_pecha/core/constants/app_assets.dart';
import 'package:flutter_pecha/core/extensions/context_ext.dart';
import 'package:flutter_pecha/core/l10n/intl_format_locale.dart';
import 'package:flutter_pecha/core/theme/app_colors.dart';
import 'package:flutter_pecha/core/utils/tibetan_numerals.dart';
import 'package:flutter_pecha/features/plans/domain/day_lock.dart';
import 'package:intl/intl.dart';

/// Shown in place of a plan day's tasks while the author has the day locked:
/// "This day is locked", plus when it opens for a timed lock.
class DayLockedView extends StatelessWidget {
  final DayLock lock;

  const DayLockedView({super.key, required this.lock});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final muted = isDark ? AppColors.textSubtleDark : AppColors.textSecondary;
    final unlocksAt = lock.unlocksAt;
    final opensAt =
        lock.mode == DayLockMode.lockedUntil && unlocksAt != null
            ? context.l10n.plan_day_opens_at(
              formatUnlocksAt(context, unlocksAt),
            )
            : null;

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 32),
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(AppAssets.lock, size: 40, color: muted),
            const SizedBox(height: 12),
            Text(
              context.l10n.plan_day_locked,
              textAlign: TextAlign.center,
              strutStyle: context.tibetanStrutStyle(16),
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
            ),
            if (opensAt != null) ...[
              const SizedBox(height: 6),
              Text(
                opensAt,
                textAlign: TextAlign.center,
                strutStyle: context.tibetanStrutStyle(14),
                style: TextStyle(fontSize: 14, color: muted),
              ),
            ],
          ],
        ),
      ),
    );
  }

  /// [unlocksAt] in the reader's time zone and locale, e.g. "Dec 8 10:30 AM".
  ///
  /// The time uses [clockTimeFormat], not `jm`, so Marathi gets "१०:३०"
  /// rather than "१०:३० a". Tibetan follows the app's date convention (as in
  /// the chat date separator): the fallback locale's month, Tibetan digits.
  static String formatUnlocksAt(BuildContext context, DateTime unlocksAt) {
    final locale = intlFormatLocaleOf(context);
    final local = unlocksAt.toLocal();
    final text =
        '${DateFormat.MMMd(locale).format(local)} '
        '${clockTimeFormat(locale).format(local)}';
    return context.isTibetanLocale ? toTibetanDigits(text) : text;
  }
}

/// Rebuilds a plan screen when a [DayLockMode.lockedUntil] day reaches its
/// `unlocks_at`, so it opens on time without a refresh, and again when the app
/// comes back to the foreground (a [Timer] does not fire while suspended).
///
/// Call [scheduleDayUnlock] from `build` with the locks on screen.
/// [onDayUnlockDue] runs before the rebuild, to refetch the opened day.
mixin DayUnlockRebuild<T extends StatefulWidget> on State<T> {
  Timer? _unlockTimer;
  DateTime? _unlockTimerAt;
  Timer? _retryTimer;
  Duration _retryWait = _firstRetry;
  bool _hasClosedDay = false;

  static const _firstRetry = Duration(seconds: 15);
  static const _longestRetry = Duration(minutes: 5);
  AppLifecycleListener? _lifecycle;

  /// Called when a scheduled unlock time passes, to retry a refusal whose time
  /// has passed, or when the app resumes with a day still closed.
  void onDayUnlockDue() {}

  @override
  void initState() {
    super.initState();
    _lifecycle = AppLifecycleListener(onResume: _onResume);
  }

  @override
  void dispose() {
    _lifecycle?.dispose();
    _unlockTimer?.cancel();
    _retryTimer?.cancel();
    super.dispose();
  }

  /// [refusedPastUnlock] is true while the server still refuses the selected
  /// day after its unlock time, as it does when this device's clock is ahead.
  /// The day is then asked for again, with growing waits.
  void scheduleDayUnlock(
    Iterable<DayLock> locks, {
    bool refusedPastUnlock = false,
  }) {
    _hasClosedDay =
        refusedPastUnlock || locks.any((lock) => lock.isClosedByAuthor());
    _scheduleRetry(refusedPastUnlock);
    final next = nextUnlockAt(locks);
    if (next == _unlockTimerAt) return;
    _unlockTimer?.cancel();
    _unlockTimerAt = next;
    if (next == null) return;
    // A moment past the unlock, so the rebuild's clock is on the open side.
    final wait = next.difference(DateTime.now()) + const Duration(seconds: 1);
    _unlockTimer = Timer(wait, _fireUnlock);
  }

  void _scheduleRetry(bool refusedPastUnlock) {
    if (!refusedPastUnlock) {
      _retryTimer?.cancel();
      _retryTimer = null;
      _retryWait = _firstRetry;
      return;
    }
    if (_retryTimer != null) return;
    _retryTimer = Timer(_retryWait, () {
      _retryTimer = null;
      final doubled = _retryWait * 2;
      _retryWait = doubled > _longestRetry ? _longestRetry : doubled;
      if (!mounted) return;
      onDayUnlockDue();
      setState(() {});
    });
  }

  /// A suspended app misses its [Timer], and the author may have opened a day
  /// meanwhile, so catch up whenever a day is closed.
  void _onResume() {
    final due = _unlockTimerAt;
    if (_hasClosedDay || (due != null && !DateTime.now().isBefore(due))) {
      _fireUnlock();
    }
  }

  void _fireUnlock() {
    _unlockTimer?.cancel();
    _unlockTimer = null;
    _unlockTimerAt = null;
    if (!mounted) return;
    onDayUnlockDue();
    setState(() {});
  }
}
