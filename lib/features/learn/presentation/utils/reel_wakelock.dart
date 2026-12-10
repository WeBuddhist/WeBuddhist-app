import 'dart:async';

import 'package:wakelock_plus/wakelock_plus.dart';

/// Keeps the screen on while a reel is playing. The video plugin does that
/// itself on iOS but not on Android, and nothing does for a carousel that is
/// about to move on by itself.
///
/// Each page holds it while it plays and lets go when it stops; the screen
/// may sleep again once no page holds it.
abstract final class ReelWakelock {
  static final _holders = <Object>{};

  static void hold(Object holder) {
    if (_holders.add(holder) && _holders.length == 1) _set(true);
  }

  static void release(Object holder) {
    if (_holders.remove(holder) && _holders.isEmpty) _set(false);
  }

  static void _set(bool on) {
    // A device that can't do it (or a build made before the plugin was
    // added) just keeps its normal screen timeout.
    unawaited(WakelockPlus.toggle(enable: on).catchError((Object _) {}));
  }
}
