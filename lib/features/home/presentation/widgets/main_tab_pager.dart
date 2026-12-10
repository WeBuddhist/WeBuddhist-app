import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_pecha/features/home/presentation/screens/main_navigation_screen.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Shows the bottom-nav tab picked by [mainNavigationIndexProvider] and slides
/// sideways to the next one when it changes.
///
/// A tab is built the first time it is needed and then kept, so coming back
/// to it shows the same scroll position. Any target slides in as if it were
/// the neighbour: Home to Me is one short slide that never builds or shows
/// the tabs in between.
///
/// The slide only runs while the pager is the screen on top. Under a pushed
/// page, or with reduced motion, the tab is swapped without animation.
///
/// A sideways drag pulls the neighbouring tab in with the finger, and back
/// out again if the finger turns round. Letting go selects that tab, however
/// short the swipe. It slides back only when the finger was moving back as it
/// lifted, or had already brought the tab almost all the way back.
///
/// A sideways scroller inside a tab (a carousel, a rail, sub-tabs) wins the
/// drag. A drag that starts with the scroller already at its edge is passed
/// on here and pulls the neighbouring tab in. One that starts in the middle
/// only runs the scroller to its edge, so flinging a rail to its end never
/// changes tab. This needs the scroller to stop at its edge (clamping
/// physics); one that bounces never reports the leftover movement.
class MainTabPager extends ConsumerStatefulWidget {
  const MainTabPager({super.key, required this.tabs});

  /// One widget per tab, in [MainTab] order.
  final List<Widget> tabs;

  static const Duration slideDuration = Duration(milliseconds: 300);
  static const Curve slideCurve = Curves.easeInOut;

  /// A finger moving back at this speed or more as it lifts, in logical
  /// pixels per second, cancels the swipe.
  static const double backVelocity = 100;

  /// A tab pulled in by less than this many logical pixels when the finger
  /// lifts slides back: the finger had brought it back itself.
  static const double minPull = 24;

  /// How close to its edge, in logical pixels, a scroller must be when a
  /// drag starts for that drag to be passed on.
  static const double edgeTolerance = 1;

  @override
  ConsumerState<MainTabPager> createState() => _MainTabPagerState();
}

class _MainTabPagerState extends ConsumerState<MainTabPager>
    with SingleTickerProviderStateMixin {
  /// How far the slide has gone: 0 shows [_current], 1 shows [_incoming].
  late final AnimationController _slide;

  /// The tab on screen when nothing is moving.
  late int _current;

  /// The tab sliding in, if any.
  int? _incoming;

  /// The side [_incoming] comes from: 1 from the right, -1 from the left.
  int _side = 1;

  /// A finger is moving the tabs. The slide's status changes are ignored
  /// meanwhile: reaching either end mid-drag decides nothing.
  bool _dragging = false;

  /// A swipe was taken back and the incoming tab is sliding out again.
  bool _returning = false;

  /// Signed drag distance as a fraction of the width: positive pulls in the
  /// next tab, negative the previous one.
  double _dragExtent = 0;

  /// The current drag was passed on by a scroller inside the tab, so it ends
  /// when the finger lifts rather than through the pager's own recogniser.
  bool _handedOff = false;

  /// The finger on screen and its speed, used to finish a passed-on drag.
  /// The inner scroller's end notification does not carry the speed.
  int? _pointer;
  VelocityTracker? _velocity;

  /// Where the inner scroller sat when the finger started dragging it. A
  /// drag is passed on only from an edge it started at.
  bool _startedAtStart = false;
  bool _startedAtEnd = false;

  /// Axis of the scroller that last moved inside a tab.
  Axis? _lastScrollAxis;

  /// Tabs that have been shown at least once. Only these are in the tree.
  final Set<int> _built = <int>{};

  @override
  void initState() {
    super.initState();
    _slide = AnimationController(vsync: this)
      ..addStatusListener(_onSlideStatus);
    _current = ref.read(mainNavigationIndexProvider);
    _built.add(_current);
  }

  @override
  void dispose() {
    _slide.dispose();
    super.dispose();
  }

  /// A covered pager has its tickers muted, so a slide started there would
  /// wait and then play when the user comes back. Swap at once instead.
  bool get _canSlide =>
      !MediaQuery.disableAnimationsOf(context) &&
      TickerMode.valuesOf(context).enabled &&
      (ModalRoute.of(context)?.isCurrent ?? true);

  void _onSlideStatus(AnimationStatus status) {
    if (_dragging) return;
    if (status == AnimationStatus.completed) _settle();
    if (status == AnimationStatus.dismissed) _clearIncoming();
  }

  /// Hides the tab that was pulled in but not selected.
  void _clearIncoming() {
    _returning = false;
    if (_incoming == null) return;
    setState(() => _incoming = null);
  }

  /// Makes the incoming tab the current one and hides the old one.
  void _settle() {
    final incoming = _incoming;
    _returning = false;
    if (incoming == null) return;
    setState(() {
      _current = incoming;
      _incoming = null;
    });
    _slide.value = 0;
  }

  void _goTo(int target) {
    assert(target >= 0 && target < widget.tabs.length);
    if (target == _incoming && !_dragging) {
      // A swipe that was just decided: the slide to it is already running.
      if (!_returning) return;
      // It was on its way out after a swipe taken back, and has now been
      // picked after all (a tap on its tab): turn the slide round.
      _returning = false;
      if (_canSlide) {
        _slide.animateTo(
          1,
          duration: MainTabPager.slideDuration * (1 - _slide.value),
          curve: Curves.easeOut,
        );
      } else {
        _settle();
      }
      return;
    }
    _dragging = false;
    _handedOff = false;
    if (_incoming != null) {
      _slide.stop();
      if (target == _current) {
        _slide.value = 0;
        _clearIncoming();
      } else {
        _settle();
      }
    }
    if (target == _current) return;

    if (!_canSlide) {
      setState(() {
        _built.add(target);
        _current = target;
      });
      return;
    }

    setState(() {
      _built.add(target);
      _incoming = target;
      _side = target > _current ? 1 : -1;
    });
    _slide.animateTo(
      1,
      duration: MainTabPager.slideDuration,
      curve: MainTabPager.slideCurve,
    );
  }

  void _onDragStart(DragStartDetails details) {
    // A slide already on its way finishes first.
    if (_incoming != null || _slide.isAnimating) return;
    _dragging = true;
    _dragExtent = 0;
  }

  void _onDragUpdate(DragUpdateDetails details) {
    // The pager's own recogniser only reports while it owns the drag.
    if (!_dragging || _handedOff) return;
    // Finger moving left pulls in the next tab.
    _dragBy(-(details.primaryDelta ?? 0));
  }

  /// Moves the tabs by [pixels] towards the next tab (negative: towards the
  /// previous one).
  void _dragBy(double pixels) {
    final width = context.size?.width ?? 0;
    if (width <= 0) return;

    var extent = (_dragExtent + pixels / width).clamp(-1.0, 1.0);
    final side = extent >= 0 ? 1 : -1;
    final neighbour = _current + side;
    final hasNeighbour = neighbour >= 0 && neighbour < widget.tabs.length;
    // Nothing before the first tab or after the last one.
    if (!hasNeighbour) extent = 0;
    _dragExtent = extent;

    if (hasNeighbour && extent != 0 && neighbour != _incoming) {
      setState(() {
        _built.add(neighbour);
        _incoming = neighbour;
        _side = side;
      });
    }
    _slide.value = extent.abs();
  }

  void _onDragEnd(DragEndDetails details) {
    if (!_dragging || _handedOff) return;
    _dragging = false;
    _finishDrag(details.primaryVelocity ?? 0);
  }

  /// Decides a finished drag: letting go selects the tab that was pulled in,
  /// unless the finger was taking it back.
  void _finishDrag(double velocity) {
    if (_incoming == null) return;

    // Positive velocity is the finger moving right. That is back towards the
    // old tab when the new one came from the right (side 1).
    final movingBack =
        velocity.abs() >= MainTabPager.backVelocity && velocity.sign == _side;
    final width = context.size?.width ?? 0;
    final pulledBack = _slide.value * width < MainTabPager.minPull;
    _release(select: !movingBack && !pulledBack);
  }

  void _onDragCancel() {
    if (!_dragging || _handedOff) return;
    _dragging = false;
    _release(select: false);
  }

  bool _onScrollNotification(ScrollNotification notification) {
    _lastScrollAxis = notification.metrics.axis;
    if (notification.metrics.axis != Axis.horizontal) return false;

    if (notification is ScrollStartNotification) {
      if (notification.dragDetails == null) return false;
      final metrics = notification.metrics;
      _startedAtStart =
          metrics.pixels <=
          metrics.minScrollExtent + MainTabPager.edgeTolerance;
      _startedAtEnd =
          metrics.pixels >=
          metrics.maxScrollExtent - MainTabPager.edgeTolerance;
    } else if (notification is OverscrollNotification) {
      // Only a finger counts; a fling that runs into the edge does not.
      if (notification.dragDetails == null) return false;
      if (!_handedOff) {
        if (_dragging || _incoming != null || _slide.isAnimating) return false;
        // A drag that began in the middle stops at the edge.
        final fromItsEdge =
            notification.overscroll > 0 ? _startedAtEnd : _startedAtStart;
        if (!fromItsEdge) return false;
        _dragging = true;
        _handedOff = true;
        _dragExtent = 0;
      }
      // Overscroll past the far end pulls in the next tab. A scroller that
      // runs right-to-left has its far end on the left.
      final reversed = notification.metrics.axisDirection == AxisDirection.left;
      _dragBy(reversed ? -notification.overscroll : notification.overscroll);
    } else if (notification is ScrollUpdateNotification &&
        _handedOff &&
        notification.dragDetails != null) {
      // The finger turned round: bring the tabs back before anything else.
      final delta = notification.scrollDelta ?? 0;
      final reversed = notification.metrics.axisDirection == AxisDirection.left;
      _dragBy(reversed ? -delta : delta);
    }
    return false;
  }

  /// Stops the Android stretch effect at an edge that has a tab beyond it:
  /// the tab moving is the feedback there.
  bool _onOverscrollIndicator(OverscrollIndicatorNotification notification) {
    if (_lastScrollAxis != Axis.horizontal) return false;
    final neighbour = _current + (notification.leading ? -1 : 1);
    if (neighbour >= 0 && neighbour < widget.tabs.length) {
      notification.disallowIndicator();
    }
    return false;
  }

  void _onPointerDown(PointerDownEvent event) {
    if (_pointer != null) return;
    _pointer = event.pointer;
    _velocity = VelocityTracker.withKind(event.kind)
      ..addPosition(event.timeStamp, event.position);
  }

  void _onPointerMove(PointerMoveEvent event) {
    if (event.pointer != _pointer) return;
    _velocity?.addPosition(event.timeStamp, event.position);
  }

  void _onPointerEnd(PointerEvent event) {
    if (event.pointer != _pointer) return;
    final velocity = _velocity?.getVelocity().pixelsPerSecond.dx ?? 0;
    _pointer = null;
    _velocity = null;
    if (!_handedOff) return;
    _handedOff = false;
    _dragging = false;
    if (event is PointerCancelEvent) {
      _release(select: false);
    } else {
      _finishDrag(velocity);
    }
  }

  /// Finishes a drag: slides on to the incoming tab and selects it, or slides
  /// back. The index is written here, once, so a swipe taken back never
  /// counts as a tab change.
  void _release({required bool select}) {
    final incoming = _incoming;
    if (incoming == null) return;
    final animate = !MediaQuery.disableAnimationsOf(context);

    if (select) {
      ref.read(mainNavigationIndexProvider.notifier).state = incoming;
      if (_slide.value >= 1 || !animate) {
        _settle();
      } else {
        _slide.animateTo(
          1,
          duration: MainTabPager.slideDuration * (1 - _slide.value),
          curve: Curves.easeOut,
        );
      }
      return;
    }

    if (_slide.value <= 0 || !animate) {
      _slide.value = 0;
      _clearIncoming();
    } else {
      _returning = true;
      _slide.animateBack(
        0,
        duration: MainTabPager.slideDuration * _slide.value,
        curve: Curves.easeOut,
      );
    }
  }

  /// Horizontal offset of tab [index], as a fraction of the pager's width.
  double _offsetOf(int index) {
    if (index == _current) return -_side * _slide.value;
    if (index == _incoming) return _side * (1 - _slide.value);
    return 0;
  }

  @override
  Widget build(BuildContext context) {
    ref.listen<int>(mainNavigationIndexProvider, (_, next) => _goTo(next));

    return GestureDetector(
      behavior: HitTestBehavior.translucent,
      onHorizontalDragStart: _onDragStart,
      onHorizontalDragUpdate: _onDragUpdate,
      onHorizontalDragEnd: _onDragEnd,
      onHorizontalDragCancel: _onDragCancel,
      child: Listener(
        onPointerDown: _onPointerDown,
        onPointerMove: _onPointerMove,
        onPointerUp: _onPointerEnd,
        onPointerCancel: _onPointerEnd,
        child: NotificationListener<OverscrollIndicatorNotification>(
          onNotification: _onOverscrollIndicator,
          child: NotificationListener<ScrollNotification>(
            onNotification: _onScrollNotification,
            child: ClipRect(
              child: Stack(
                fit: StackFit.expand,
                children: [
                  for (var i = 0; i < widget.tabs.length; i++)
                    if (_built.contains(i))
                      KeyedSubtree(key: ValueKey<int>(i), child: _buildSlot(i)),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  /// Every tab keeps the same wrappers whether it is shown or hidden, so
  /// hiding it never rebuilds it from scratch.
  Widget _buildSlot(int index) {
    final visible = index == _current || index == _incoming;
    return Offstage(
      offstage: !visible,
      child: TickerMode(
        enabled: visible,
        // A hidden tab's heroes take no part in a page transition.
        child: HeroMode(
          enabled: visible,
          child: AnimatedBuilder(
            animation: _slide,
            child: widget.tabs[index],
            builder:
                (context, child) => FractionalTranslation(
                  translation: Offset(_offsetOf(index), 0),
                  child: child,
                ),
          ),
        ),
      ),
    );
  }
}
