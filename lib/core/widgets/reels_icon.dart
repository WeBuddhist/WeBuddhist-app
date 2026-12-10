import 'package:flutter/widgets.dart';

/// The Learn tab's reels glyph: a portrait rounded rectangle, like a phone
/// screen, with a play triangle in the middle. Phosphor doesn't ship one, so
/// it is drawn on Phosphor's 256×256 grid: Regular at a 16 stroke with round
/// caps and joins, and Fill as the solid rectangle with the triangle cut out.
///
/// Like [Icon], it takes its size and colour from the ambient [IconTheme]
/// unless [size] or [color] is given.
class ReelsIcon extends StatelessWidget {
  const ReelsIcon({super.key, this.fill = false, this.size, this.color});

  /// The filled weight, for a selected tab; otherwise the regular outline.
  final bool fill;
  final double? size;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final iconTheme = IconTheme.of(context);
    final iconSize = size ?? iconTheme.size ?? 24;
    final iconColor = color ?? iconTheme.color ?? const Color(0xFF000000);
    return SizedBox.square(
      dimension: iconSize,
      child: CustomPaint(painter: _ReelsPainter(fill: fill, color: iconColor)),
    );
  }
}

class _ReelsPainter extends CustomPainter {
  _ReelsPainter({required this.fill, required this.color});

  final bool fill;
  final Color color;

  /// A play triangle pointing right, its centroid at the grid's centre.
  static Path _play({required double width, required double height}) {
    final left = 128 - width / 3;
    return Path()
      ..moveTo(left, 128 - height / 2)
      ..lineTo(left, 128 + height / 2)
      ..lineTo(left + width, 128)
      ..close();
  }

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.scale(size.width / 256, size.height / 256);
    if (fill) {
      _paintFill(canvas);
    } else {
      _paintRegular(canvas);
    }
    canvas.restore();
  }

  void _paintRegular(Canvas canvas) {
    final paint =
        Paint()
          ..color = color
          ..style = PaintingStyle.stroke
          ..strokeWidth = 16
          ..strokeCap = StrokeCap.round
          ..strokeJoin = StrokeJoin.round;

    canvas.drawRRect(
      RRect.fromLTRBR(56, 40, 200, 216, const Radius.circular(44)),
      paint,
    );
    // Big enough that the triangle stays open at 24pt; the Fill hole runs
    // along this triangle's centre line.
    canvas.drawPath(_play(width: 60, height: 70), paint);
  }

  void _paintFill(Canvas canvas) {
    // The rectangle's outer edge matches the outline's, so the selected icon
    // isn't smaller than the unselected one.
    canvas.saveLayer(const Rect.fromLTWH(0, 0, 256, 256), Paint());
    canvas.drawRRect(
      RRect.fromLTRBR(48, 32, 208, 224, const Radius.circular(52)),
      Paint()..color = color,
    );

    // The triangle's corners are rounded by stroking the hole as well.
    final hole =
        Paint()
          ..blendMode = BlendMode.clear
          ..strokeWidth = 12
          ..strokeJoin = StrokeJoin.round;
    final play = _play(width: 50, height: 58);
    canvas.drawPath(play, hole..style = PaintingStyle.fill);
    canvas.drawPath(play, hole..style = PaintingStyle.stroke);
    canvas.restore();
  }

  @override
  bool shouldRepaint(_ReelsPainter oldDelegate) =>
      oldDelegate.fill != fill || oldDelegate.color != color;
}
