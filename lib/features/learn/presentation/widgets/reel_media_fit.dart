import 'package:flutter/material.dart';

/// Fills the page with media that's close to the page's shape (9:16 on a
/// phone), and fits anything wider whole, on the feed background, so text
/// baked into the frame isn't cut off.
class ReelMediaFit extends StatelessWidget {
  const ReelMediaFit({
    super.key,
    required this.aspectRatio,
    required this.child,
  });

  final double? aspectRatio;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final ratio = aspectRatio;
        if (ratio == null || constraints.maxHeight == 0) {
          return SizedBox.expand(child: child);
        }
        final pageRatio = constraints.maxWidth / constraints.maxHeight;
        final cover = (ratio - pageRatio).abs() / pageRatio < 0.2;
        return FittedBox(
          fit: cover ? BoxFit.cover : BoxFit.contain,
          clipBehavior: Clip.hardEdge,
          child: SizedBox(width: 1000 * ratio, height: 1000, child: child),
        );
      },
    );
  }
}
