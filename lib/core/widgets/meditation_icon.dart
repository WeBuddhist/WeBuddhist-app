import 'package:flutter/widgets.dart';

/// The Practice tab's meditation figure, a Phosphor-style icon that Phosphor
/// itself doesn't ship. Drawn from the design's SVGs (256×256 grid, Regular
/// at a 16 stroke and Fill), so it sits beside Phosphor glyphs at any size.
///
/// Like [Icon], it takes its size and colour from the ambient [IconTheme]
/// unless [size] or [color] is given.
class MeditationIcon extends StatelessWidget {
  const MeditationIcon({super.key, this.fill = false, this.size, this.color});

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
      child: CustomPaint(
        painter: _MeditationPainter(fill: fill, color: iconColor),
      ),
    );
  }
}

class _MeditationPainter extends CustomPainter {
  _MeditationPainter({required this.fill, required this.color});

  final bool fill;
  final Color color;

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

    canvas.drawCircle(const Offset(128, 49), 30, paint);

    // Torso and arms, down to the hands resting on the knees.
    final body =
        Path()
          ..moveTo(102, 130)
          ..cubicTo(100, 149, 96, 161, 80, 174)
          ..cubicTo(68, 184, 55, 190, 50, 180)
          ..cubicTo(45, 169, 62, 159, 73, 146)
          ..cubicTo(84, 133, 81, 119, 94, 106)
          ..cubicTo(109, 92, 147, 92, 162, 106)
          ..cubicTo(175, 119, 172, 133, 183, 146)
          ..cubicTo(194, 159, 211, 169, 206, 180)
          ..cubicTo(201, 190, 188, 184, 176, 174)
          ..cubicTo(160, 161, 156, 149, 154, 130);
    canvas.drawPath(body, paint);

    // Crossed legs.
    final legs =
        Path()
          ..moveTo(80, 174)
          ..cubicTo(99, 176, 113, 186, 128, 196)
          ..moveTo(176, 174)
          ..cubicTo(153, 175, 130, 195, 108, 209)
          ..cubicTo(85, 224, 59, 225, 48, 210)
          ..cubicTo(40, 199, 45, 189, 53, 184)
          ..moveTo(115, 205)
          ..cubicTo(137, 219, 165, 225, 189, 221)
          ..cubicTo(210, 217, 216, 200, 203, 184);
    canvas.drawPath(legs, paint);
  }

  void _paintFill(Canvas canvas) {
    final paint = Paint()..color = color;
    const tip = Radius.circular(6);

    canvas.drawCircle(const Offset(128, 47), 39, paint);

    // The silhouette, with the arm and leg lines cut out of it.
    final body =
        Path()
          ..fillType = PathFillType.evenOdd
          ..moveTo(128, 91)
          ..cubicTo(93, 91, 78, 102, 70, 125)
          ..cubicTo(64, 144, 50, 152, 37, 165)
          ..cubicTo(27, 175, 30, 188, 43, 193)
          ..cubicTo(29, 208, 40, 230, 62, 236)
          ..cubicTo(83, 242, 109, 233, 125, 223)
          ..cubicTo(150, 238, 179, 243, 201, 235)
          ..cubicTo(223, 227, 229, 207, 213, 193)
          ..cubicTo(226, 188, 229, 175, 219, 165)
          ..cubicTo(206, 152, 192, 144, 186, 125)
          ..cubicTo(178, 102, 163, 91, 128, 91)
          ..close()
          ..moveTo(88, 128)
          ..arcToPoint(const Offset(100, 128), radius: tip)
          ..cubicTo(99, 151, 85, 171, 66, 184)
          ..arcToPoint(const Offset(59, 174), radius: tip)
          ..cubicTo(76, 162, 87, 146, 88, 128)
          ..close()
          ..moveTo(156, 128)
          ..arcToPoint(const Offset(168, 128), radius: tip)
          ..cubicTo(169, 146, 180, 162, 197, 174)
          ..arcToPoint(const Offset(190, 184), radius: tip)
          ..cubicTo(171, 171, 157, 151, 156, 128)
          ..close()
          ..moveTo(55, 194)
          ..cubicTo(77, 184, 99, 193, 120, 207)
          ..lineTo(110, 215)
          ..cubicTo(91, 201, 74, 198, 60, 205)
          ..arcToPoint(const Offset(55, 194), radius: tip)
          ..close()
          ..moveTo(198, 194)
          ..arcToPoint(const Offset(201, 205), radius: tip)
          ..cubicTo(179, 197, 151, 210, 132, 224)
          ..arcToPoint(const Offset(125, 214), radius: tip)
          ..cubicTo(148, 197, 176, 185, 198, 194)
          ..close();
    canvas.drawPath(body, paint);
  }

  @override
  bool shouldRepaint(_MeditationPainter oldDelegate) =>
      oldDelegate.fill != fill || oldDelegate.color != color;
}
