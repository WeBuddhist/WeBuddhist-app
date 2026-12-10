import 'package:flutter/widgets.dart';

/// The Learn tab's reels glyph: a rounded square with a clapperboard band on
/// top (split off by a line, two slashes in it) and a play triangle below.
/// Phosphor doesn't ship one, so it is drawn on Phosphor's 256×256 grid,
/// Regular at a 16 stroke with round caps and joins, and Fill as the solid
/// square with the band line, slashes and triangle cut out of it.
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

  // The band line and the slashes in the band above it.
  static const _bandY = 92.0;
  static const _slashes = [
    (Offset(95, 40), Offset(117, _bandY)),
    (Offset(146, 40), Offset(168, _bandY)),
  ];

  // The play triangle, centred (by eye) in the area under the band.
  static final _play =
      Path()
        ..moveTo(110, 128)
        ..lineTo(110, 180)
        ..lineTo(155, 154)
        ..close();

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
      RRect.fromLTRBR(40, 40, 216, 216, const Radius.circular(44)),
      paint,
    );
    canvas.drawLine(const Offset(40, _bandY), const Offset(216, _bandY), paint);
    for (final (from, to) in _slashes) {
      canvas.drawLine(from, to, paint);
    }
    canvas.drawPath(_play, paint);
  }

  void _paintFill(Canvas canvas) {
    // The square's outer edge matches the outline's, so the selected icon
    // isn't smaller than the unselected one.
    canvas.saveLayer(const Rect.fromLTWH(0, 0, 256, 256), Paint());
    canvas.drawRRect(
      RRect.fromLTRBR(32, 32, 224, 224, const Radius.circular(52)),
      Paint()..color = color,
    );

    final cut =
        Paint()
          ..blendMode = BlendMode.clear
          ..style = PaintingStyle.stroke
          ..strokeWidth = 16
          ..strokeCap = StrokeCap.butt;
    // Run the cuts past the edges so they go clean through.
    canvas.drawLine(const Offset(0, _bandY), const Offset(256, _bandY), cut);
    for (final (from, to) in _slashes) {
      final step = (to - from) / (to.dy - from.dy);
      canvas.drawLine(from - step * 16, to + step * 4, cut);
    }

    // A slightly smaller triangle, its corners rounded by a thinner stroke,
    // so the hole reads the same size as the outline's triangle.
    final hole =
        Paint()
          ..blendMode = BlendMode.clear
          ..strokeWidth = 8
          ..strokeJoin = StrokeJoin.round;
    canvas.drawPath(_play, hole..style = PaintingStyle.fill);
    canvas.drawPath(_play, hole..style = PaintingStyle.stroke);
    canvas.restore();
  }

  @override
  bool shouldRepaint(_ReelsPainter oldDelegate) =>
      oldDelegate.fill != fill || oldDelegate.color != color;
}
