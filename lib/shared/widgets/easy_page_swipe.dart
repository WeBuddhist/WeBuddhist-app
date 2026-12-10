import 'dart:async';

import 'package:flutter/gestures.dart';
import 'package:flutter/widgets.dart';

/// Makes the paged scroller in [child] (a [PageView] or a `TabBarView`) turn
/// the page on any swipe, however short.
///
/// On its own such a scroller turns only when dragged past half way or
/// flicked fast, and springs back otherwise. Here, letting go after moving
/// towards the next page goes to it. The page stays only when the finger was
/// moving back as it lifted.
///
/// Flutter puts its own page-snapping physics in front of any `physics`
/// passed to these widgets, so the rule cannot be changed there. This widget
/// leaves the scroller as it is and, when the finger lifts, sends the page
/// where it should land before the spring-back has drawn a frame.
///
/// Only the paged scroller directly inside is affected, not scrollers nested
/// in its pages. The first and last page are never passed.
class EasyPageSwipe extends StatefulWidget {
  const EasyPageSwipe({super.key, required this.child});

  final Widget child;

  static const Duration turnDuration = Duration(milliseconds: 250);
  static const Curve turnCurve = Curves.easeOut;

  /// A finger moving back at this speed or more as it lifts, in logical
  /// pixels per second, keeps the page it started on.
  static const double backVelocity = 100;

  @override
  State<EasyPageSwipe> createState() => _EasyPageSwipeState();
}

class _EasyPageSwipeState extends State<EasyPageSwipe> {
  /// The scroller being dragged and where it was when the drag began. Null
  /// when the finger on screen is not dragging it.
  ScrollPosition? _position;
  double? _startPixels;

  int? _pointer;
  VelocityTracker? _velocity;

  bool _onScrollNotification(ScrollNotification notification) {
    if (notification.depth != 0) return false;
    if (notification.metrics.axis != Axis.horizontal) return false;
    if (notification is! ScrollStartNotification) return false;
    if (notification.dragDetails == null) return false;
    final context = notification.context;
    if (context == null) return false;

    _position = Scrollable.maybeOf(context)?.position;
    _startPixels = notification.metrics.pixels;
    return false;
  }

  void _onPointerDown(PointerDownEvent event) {
    if (_pointer != null) return;
    _pointer = event.pointer;
    _position = null;
    _startPixels = null;
    _velocity = VelocityTracker.withKind(event.kind)
      ..addPosition(event.timeStamp, event.position);
  }

  void _onPointerMove(PointerMoveEvent event) {
    if (event.pointer != _pointer) return;
    _velocity?.addPosition(event.timeStamp, event.position);
  }

  void _onPointerUp(PointerUpEvent event) {
    if (event.pointer != _pointer) return;
    final fingerVelocity = _velocity?.getVelocity().pixelsPerSecond.dx ?? 0;
    final position = _position;
    final startPixels = _startPixels;
    _reset();
    if (position == null || startPixels == null) return;

    // This runs before the scroller itself hears that the finger lifted.
    // Wait for it to start its own settle, then replace that, still within
    // the same frame.
    scheduleMicrotask(() {
      if (!mounted) return;
      _turnPage(position, startPixels, fingerVelocity);
    });
  }

  void _onPointerCancel(PointerCancelEvent event) {
    if (event.pointer != _pointer) return;
    _reset();
  }

  void _reset() {
    _pointer = null;
    _velocity = null;
    _position = null;
    _startPixels = null;
  }

  void _turnPage(
    ScrollPosition position,
    double startPixels,
    double fingerVelocity,
  ) {
    if (!position.hasPixels || !position.hasContentDimensions) return;
    // A page can be narrower than the scroller (cards that let the next
    // one peek in).
    final ScrollMetrics metrics = position;
    final pageExtent =
        position.viewportDimension *
        (metrics is PageMetrics ? metrics.viewportFraction : 1.0);
    if (pageExtent <= 0) return;

    final moved = position.pixels - startPixels;
    // Not moved: nothing to decide. More than a page: the finger has already
    // put it where it wants it.
    if (moved == 0 || moved.abs() > pageExtent) return;

    // A finger moving right takes the pages back towards the start, unless
    // the scroller runs right-to-left.
    final reversed = position.axisDirection == AxisDirection.left;
    final scrollVelocity = reversed ? fingerVelocity : -fingerVelocity;
    final movingBack =
        scrollVelocity.abs() >= EasyPageSwipe.backVelocity &&
        scrollVelocity.sign != moved.sign;

    final startPage = startPixels / pageExtent;
    final double page;
    if (movingBack) {
      page = startPage.roundToDouble();
    } else if (moved > 0) {
      page = (startPage + 0.001).floorToDouble() + 1;
    } else {
      page = (startPage - 0.001).ceilToDouble() - 1;
    }

    final target = (page * pageExtent).clamp(
      position.minScrollExtent,
      position.maxScrollExtent,
    );
    if ((target - position.pixels).abs() < 0.5) return;
    unawaited(
      position.animateTo(
        target,
        duration: EasyPageSwipe.turnDuration,
        curve: EasyPageSwipe.turnCurve,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Listener(
      onPointerDown: _onPointerDown,
      onPointerMove: _onPointerMove,
      onPointerUp: _onPointerUp,
      onPointerCancel: _onPointerCancel,
      child: NotificationListener<ScrollNotification>(
        onNotification: _onScrollNotification,
        child: widget.child,
      ),
    );
  }
}
