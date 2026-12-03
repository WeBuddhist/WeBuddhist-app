import 'package:flutter/foundation.dart';
import 'package:flutter_pecha/features/timer/domain/entities/preset_timer.dart';

/// Route extra for the active timer screen when the caller wants to know that
/// the timer ran its full length. Other callers pass a [PresetTimer] alone.
class ActiveTimerArgs {
  const ActiveTimerArgs({required this.timer, this.onRanToEnd});

  final PresetTimer timer;
  final VoidCallback? onRanToEnd;
}
