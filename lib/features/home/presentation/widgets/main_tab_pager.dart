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
class MainTabPager extends ConsumerStatefulWidget {
  const MainTabPager({super.key, required this.tabs});

  /// One widget per tab, in [MainTab] order.
  final List<Widget> tabs;

  static const Duration slideDuration = Duration(milliseconds: 300);
  static const Curve slideCurve = Curves.easeInOut;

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
    if (status == AnimationStatus.completed) _settle();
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
    if (target == _incoming) return;
    if (_incoming != null) {
      _slide.stop();
      _settle();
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

  /// Horizontal offset of tab [index], as a fraction of the pager's width.
  double _offsetOf(int index) {
    if (index == _current) return -_side * _slide.value;
    if (index == _incoming) return _side * (1 - _slide.value);
    return 0;
  }

  @override
  Widget build(BuildContext context) {
    ref.listen<int>(mainNavigationIndexProvider, (_, next) => _goTo(next));

    return ClipRect(
      child: Stack(
        fit: StackFit.expand,
        children: [
          for (var i = 0; i < widget.tabs.length; i++)
            if (_built.contains(i))
              KeyedSubtree(key: ValueKey<int>(i), child: _buildSlot(i)),
        ],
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
