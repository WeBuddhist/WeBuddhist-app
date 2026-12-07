import 'package:flutter/material.dart';
import 'package:flutter_pecha/core/extensions/context_ext.dart';

/// The blinking "live" dot: a red dot in a soft halo that swells in and
/// fades out, about once a second, while the dot pops. Says something is
/// live right now. The halo stays still when the system asks for less
/// motion.
class LiveDot extends StatelessWidget {
  const LiveDot({super.key, this.size = 10, this.color = liveRed});

  /// Diameter of the dot; the halo, and the widget, are twice that.
  final double size;
  final Color color;

  static const liveRed = Color(0xFFFF0000);

  /// The halo's opacity at its fullest.
  static const haloAlpha = 0.2;

  @override
  Widget build(BuildContext context) {
    if (MediaQuery.disableAnimationsOf(context)) {
      return _LiveDotFrame(size: size, color: color);
    }
    return _BlinkingLiveDot(size: size, color: color);
  }
}

/// One frame of the dot: [halo] is the halo's opacity (0–1) and scale
/// (½–1), [dot] the dot's scale.
class _LiveDotFrame extends StatelessWidget {
  const _LiveDotFrame({
    required this.size,
    required this.color,
    this.halo = 1,
    this.haloScale = 1,
    this.dot = 1,
  });

  final double size;
  final Color color;
  final double halo;
  final double haloScale;
  final double dot;

  @override
  Widget build(BuildContext context) {
    return SizedBox.square(
      dimension: size * 2,
      child: Stack(
        alignment: Alignment.center,
        children: [
          Transform.scale(
            scale: haloScale,
            child: DecoratedBox(
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: color.withValues(alpha: LiveDot.haloAlpha * halo),
              ),
              child: SizedBox.square(dimension: size * 2),
            ),
          ),
          Transform.scale(
            scale: dot,
            child: DecoratedBox(
              decoration: BoxDecoration(shape: BoxShape.circle, color: color),
              child: SizedBox.square(dimension: size),
            ),
          ),
        ],
      ),
    );
  }
}

class _BlinkingLiveDot extends StatefulWidget {
  const _BlinkingLiveDot({required this.size, required this.color});

  final double size;
  final Color color;

  @override
  State<_BlinkingLiveDot> createState() => _BlinkingLiveDotState();
}

class _BlinkingLiveDotState extends State<_BlinkingLiveDot>
    with SingleTickerProviderStateMixin {
  /// One blink. The design loops three of them in 3.6 s.
  static const _period = Duration(milliseconds: 1200);

  // When, as parts of a blink, the halo is full, starts to fade and is gone,
  // and when the dot is at its largest and back.
  static const _haloIn = 0.2917;
  static const _haloOut = 0.625;
  static const _haloGone = 0.9167;
  static const _dotPeak = 0.1667;
  static const _dotBack = 0.4167;

  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: _period,
  )..repeat();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  static double _part(double t, double from, double to) =>
      ((t - from) / (to - from)).clamp(0.0, 1.0);

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, _) {
        final t = _controller.value;
        final double halo;
        final double haloScale;
        if (t < _haloIn) {
          final p = Curves.easeOut.transform(_part(t, 0, _haloIn));
          halo = p;
          haloScale = 0.5 + 0.5 * p;
        } else if (t < _haloGone) {
          halo = 1 - Curves.easeIn.transform(_part(t, _haloOut, _haloGone));
          haloScale = 1;
        } else {
          // Shrinks back unseen, ready for the next blink.
          halo = 0;
          haloScale =
              1 - 0.5 * Curves.easeInOut.transform(_part(t, _haloGone, 1));
        }
        final dot =
            t < _dotPeak
                ? 1 + 0.1 * Curves.easeOut.transform(_part(t, 0, _dotPeak))
                : 1.1 -
                    0.1 *
                        Curves.easeInOut.transform(
                          _part(t, _dotPeak, _dotBack),
                        );
        return _LiveDotFrame(
          size: widget.size,
          color: widget.color,
          halo: halo,
          haloScale: haloScale,
          dot: dot,
        );
      },
    );
  }
}

/// The red "LIVE" tag on a live event's picture.
class LiveBadge extends StatelessWidget {
  const LiveBadge({super.key});

  static const color = Color(0xFFDE2929);

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(8, 4, 9, 4),
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(6),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 7,
            height: 7,
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(4),
            ),
          ),
          const SizedBox(width: 5),
          Text(
            context.l10n.event_live_badge,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 12,
              fontWeight: FontWeight.w700,
              height: 1.2,
            ),
          ),
        ],
      ),
    );
  }
}
