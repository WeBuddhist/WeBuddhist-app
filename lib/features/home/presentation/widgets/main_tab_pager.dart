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
/// A sideways drag pulls the neighbouring tab in with the finger. Letting go
/// past half way, or with a fling towards it, selects that tab; anything less
/// slides back and leaves the index alone.
class MainTabPager extends ConsumerStatefulWidget {
  const MainTabPager({super.key, required this.tabs});

  /// One widget per tab, in [MainTab] order.
  final List<Widget> tabs;

  static const Duration slideDuration = Duration(milliseconds: 300);
  static const Curve slideCurve = Curves.easeInOut;

  /// Release speed, in logical pixels per second, that counts as a fling.
  static const double flingVelocity = 500;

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

  /// Signed drag distance as a fraction of the width: positive pulls in the
  /// next tab, negative the previous one.
  double _dragExtent = 0;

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
    if (_incoming == null) return;
    setState(() => _incoming = null);
  }

  /// Makes the incoming tab the current one and hides the old one.
  void _settle() {
    final incoming = _incoming;
    if (incoming == null) return;
    setState(() {
      _current = incoming;
      _incoming = null;
    });
    _slide.value = 0;
  }

  void _goTo(int target) {
    assert(target >= 0 && target < widget.tabs.length);
    // A swipe that was just decided: the slide to it is already running.
    if (target == _incoming && !_dragging) return;
    _dragging = false;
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
    if (!_dragging) return;
    final width = context.size?.width ?? 0;
    if (width <= 0) return;

    // Finger moving left pulls in the next tab.
    var extent = (_dragExtent - (details.primaryDelta ?? 0) / width).clamp(
      -1.0,
      1.0,
    );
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
    if (!_dragging) return;
    _dragging = false;
    final incoming = _incoming;
    if (incoming == null) return;

    // Positive velocity is the finger moving right, which pulls in a tab
    // from the left (side -1).
    final velocity = details.primaryVelocity ?? 0;
    final flung = velocity.abs() >= MainTabPager.flingVelocity;
    final flungTowardsIncoming = flung && velocity.sign != _side;
    final select = flung ? flungTowardsIncoming : _slide.value > 0.5;
    _release(select: select);
  }

  void _onDragCancel() {
    if (!_dragging) return;
    _dragging = false;
    _release(select: false);
  }

  /// Finishes a drag: slides on to the incoming tab and selects it, or slides
  /// back. The index is written here, once, so a half swipe never counts as a
  /// tab change.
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
    );
  }
}
