import 'package:flutter/material.dart';
import 'package:flutter_pecha/core/extensions/context_ext.dart';
import 'package:flutter_pecha/core/utils/tibetan_numerals.dart';
import 'package:flutter_pecha/features/learn/presentation/widgets/learn_style.dart';

/// Figma "Learn / Progress". While playing: a 2pt line. While paused or
/// being dragged ("Scrubbing"): a 4pt track, a 14pt knob and the time above
/// it. The finger stays 1:1 on the bar; the video seeks as it moves.
class ReelProgressBar extends StatefulWidget {
  const ReelProgressBar({
    super.key,
    required this.position,
    required this.duration,
    required this.expanded,
    required this.onScrubStart,
    required this.onScrub,
    required this.onScrubEnd,
  });

  final Duration position;
  final Duration duration;

  /// Paused: show the thick bar even without a finger on it.
  final bool expanded;
  final VoidCallback onScrubStart;
  final ValueChanged<Duration> onScrub;
  final ValueChanged<Duration> onScrubEnd;

  /// Height of the scrubbing layout; also the touch area.
  static const height = 40.0;

  @override
  State<ReelProgressBar> createState() => _ReelProgressBarState();
}

class _ReelProgressBarState extends State<ReelProgressBar> {
  double? _dragFraction;

  double get _fraction {
    final drag = _dragFraction;
    if (drag != null) return drag;
    final total = widget.duration.inMilliseconds;
    if (total <= 0) return 0;
    return (widget.position.inMilliseconds / total).clamp(0.0, 1.0);
  }

  Duration _at(double fraction) => Duration(
    milliseconds: (widget.duration.inMilliseconds * fraction).round(),
  );

  void _update(Offset local, double width) {
    final fraction = (local.dx / width).clamp(0.0, 1.0);
    setState(() => _dragFraction = fraction);
    widget.onScrub(_at(fraction));
  }

  @override
  Widget build(BuildContext context) {
    final motion = LearnMotion.of(context);
    final thick = widget.expanded || _dragFraction != null;
    final fraction = _fraction;
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        // Translucent: the strip runs under the caption and the rail's last
        // button, which still take taps; it only adds the sideways drag.
        return GestureDetector(
          behavior: HitTestBehavior.translucent,
          onHorizontalDragStart: (d) {
            widget.onScrubStart();
            _update(d.localPosition, width);
          },
          onHorizontalDragUpdate: (d) => _update(d.localPosition, width),
          onHorizontalDragEnd: (_) => _end(),
          onHorizontalDragCancel: _end,
          child: SizedBox(
            height: ReelProgressBar.height,
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                // Time, only while scrubbing.
                Positioned(
                  left: 0,
                  top: 0,
                  child: AnimatedOpacity(
                    opacity: thick ? 1 : 0,
                    duration: motion(
                      thick ? LearnMotion.appear : LearnMotion.leave,
                    ),
                    curve: thick ? LearnMotion.enter : LearnMotion.exit,
                    // Drawn only; a tap there belongs to what's under it.
                    child: IgnorePointer(
                      child: Text(
                        _timeLabel(context, _at(fraction), widget.duration),
                        style: LearnStyle.railLabel(context),
                      ),
                    ),
                  ),
                ),
                // Track and played part. The box sits 2pt above the nav, so
                // the thin line ends 4pt above it and the scrubbing track
                // 12pt above it, as in the Figma frames.
                Positioned(
                  left: 0,
                  right: 0,
                  bottom: thick ? 10 : 2,
                  child: AnimatedContainer(
                    duration: motion(LearnMotion.resize),
                    curve: LearnMotion.inOut,
                    height: thick ? 4 : 2,
                    decoration: BoxDecoration(
                      color: LearnStyle.track,
                      borderRadius: BorderRadius.circular(2),
                    ),
                    alignment: Alignment.centerLeft,
                    child: FractionallySizedBox(
                      widthFactor: fraction,
                      heightFactor: 1,
                      child: const DecoratedBox(
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.all(Radius.circular(2)),
                        ),
                      ),
                    ),
                  ),
                ),
                if (thick)
                  Positioned(
                    left: (width * fraction - 7).clamp(-7.0, width - 7),
                    bottom: 5,
                    child: const SizedBox.square(
                      dimension: 14,
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          color: Colors.white,
                          shape: BoxShape.circle,
                          boxShadow: [
                            BoxShadow(color: Color(0x59000000), blurRadius: 4),
                          ],
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        );
      },
    );
  }

  void _end() {
    final fraction = _dragFraction;
    if (fraction == null) return;
    setState(() => _dragFraction = null);
    widget.onScrubEnd(_at(fraction));
  }

  static String _timeLabel(BuildContext context, Duration at, Duration total) {
    final text = '${_clock(at)} / ${_clock(total)}';
    return context.isTibetanLocale ? toTibetanDigits(text) : text;
  }

  static String _clock(Duration d) {
    final minutes = d.inMinutes;
    final seconds = d.inSeconds.remainder(60).toString().padLeft(2, '0');
    return '$minutes:$seconds';
  }
}
