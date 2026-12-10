import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_pecha/core/widgets/reels_icon.dart';
import 'package:flutter_test/flutter_test.dart';

Future<void> _pump(WidgetTester tester, Widget child, {Key? boundary}) {
  return tester.pumpWidget(
    Directionality(
      textDirection: TextDirection.ltr,
      child: Center(child: RepaintBoundary(key: boundary, child: child)),
    ),
  );
}

/// Draws [icon] at 256, so pixels line up with the 256-unit grid it is drawn
/// on, and returns its RGBA bytes.
Future<ByteData> _pixels(WidgetTester tester, ReelsIcon icon) async {
  final boundary = GlobalKey();
  await _pump(
    tester,
    IconTheme(
      data: const IconThemeData(size: 256, color: Color(0xFFFF0000)),
      child: icon,
    ),
    boundary: boundary,
  );
  final render =
      boundary.currentContext!.findRenderObject()! as RenderRepaintBoundary;
  return (await tester.runAsync(() async {
    final image = await render.toImage();
    return image.toByteData(format: ui.ImageByteFormat.rawRgba);
  }))!;
}

/// The colour drawn at ([x], [y]) on the 256 grid, as 0xAARRGGBB.
int _at(ByteData pixels, int x, int y) {
  final i = (y * 256 + x) * 4;
  final r = pixels.getUint8(i);
  final g = pixels.getUint8(i + 1);
  final b = pixels.getUint8(i + 2);
  final a = pixels.getUint8(i + 3);
  return (a << 24) | (r << 16) | (g << 8) | b;
}

const _red = 0xFFFF0000;
const _clear = 0x00000000;

void main() {
  testWidgets('takes its size from the IconTheme, like an Icon', (
    tester,
  ) async {
    await _pump(
      tester,
      const IconTheme(data: IconThemeData(size: 30), child: ReelsIcon()),
    );

    expect(tester.getSize(find.byType(ReelsIcon)), const Size(30, 30));
  });

  testWidgets('its own size wins over the IconTheme', (tester) async {
    await _pump(
      tester,
      const IconTheme(
        data: IconThemeData(size: 30),
        child: ReelsIcon(size: 18),
      ),
    );

    expect(tester.getSize(find.byType(ReelsIcon)), const Size(18, 18));
  });

  testWidgets('is 24 with no size anywhere', (tester) async {
    await _pump(tester, const ReelsIcon(fill: true));

    expect(tester.getSize(find.byType(ReelsIcon)), const Size(24, 24));
  });

  testWidgets('regular is an outline in the IconTheme colour', (tester) async {
    final pixels = await _pixels(tester, const ReelsIcon());

    expect(_at(pixels, 56, 128), _red, reason: 'left side of the rectangle');
    expect(_at(pixels, 128, 40), _red, reason: 'top of the rectangle');
    expect(_at(pixels, 113, 128), _red, reason: 'the play triangle');
    expect(_at(pixels, 128, 128), _clear, reason: 'the triangle is open');
    expect(_at(pixels, 80, 190), _clear, reason: 'inside the rectangle');
    expect(_at(pixels, 30, 128), _clear, reason: 'beside it: it is portrait');
  });

  testWidgets('fill is solid with the play cut out', (tester) async {
    final pixels = await _pixels(tester, const ReelsIcon(fill: true));

    expect(_at(pixels, 80, 190), _red, reason: 'the rectangle is solid');
    expect(_at(pixels, 52, 128), _red, reason: 'as wide as the outline');
    expect(_at(pixels, 128, 128), _clear, reason: 'the play is cut');
    expect(_at(pixels, 150, 128), _clear, reason: 'up to its tip');
    expect(_at(pixels, 40, 128), _clear, reason: 'beside it: it is portrait');
    expect(_at(pixels, 10, 10), _clear, reason: 'outside the rectangle');
  });
}
