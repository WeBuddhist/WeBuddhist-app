import 'package:flutter/material.dart';
import 'package:flutter_pecha/core/extensions/context_ext.dart';
import 'package:flutter_pecha/core/theme/app_colors.dart';

/// A red dot with a ring that grows and fades from it, over and over: says
/// something is live right now. Still when the system asks for less motion.
class LiveDot extends StatelessWidget {
  const LiveDot({super.key, this.size = 8, this.color = liveRed});

  /// Diameter of the dot; the ring reaches twice that.
  final double size;
  final Color color;

  static const liveRed = Color(0xFFE53935);

  @override
  Widget build(BuildContext context) {
    final core = Container(
      width: size,
      height: size,
      decoration: BoxDecoration(shape: BoxShape.circle, color: color),
    );
    if (MediaQuery.disableAnimationsOf(context)) {
      return SizedBox.square(dimension: size * 2, child: Center(child: core));
    }
    return _PulsingLiveDot(size: size, color: color, core: core);
  }
}

class _PulsingLiveDot extends StatefulWidget {
  const _PulsingLiveDot({
    required this.size,
    required this.color,
    required this.core,
  });

  final double size;
  final Color color;
  final Widget core;

  @override
  State<_PulsingLiveDot> createState() => _PulsingLiveDotState();
}

class _PulsingLiveDotState extends State<_PulsingLiveDot>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1400),
  )..repeat();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final size = widget.size;
    return SizedBox.square(
      dimension: size * 2,
      child: AnimatedBuilder(
        animation: _controller,
        builder: (context, child) {
          final t = _controller.value;
          return Stack(
            alignment: Alignment.center,
            children: [
              Container(
                width: size * (1 + t),
                height: size * (1 + t),
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: widget.color.withValues(alpha: 0.4 * (1 - t)),
                ),
              ),
              child!,
            ],
          );
        },
        child: widget.core,
      ),
    );
  }
}

/// The red "LIVE" tag: on a live event's picture, and before the Home live
/// events heading.
class LiveBadge extends StatelessWidget {
  const LiveBadge({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(8, 4, 9, 4),
      decoration: BoxDecoration(
        color: AppColors.error,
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
