import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_pecha/core/constants/app_assets.dart';
import 'package:flutter_pecha/core/extensions/context_ext.dart';
import 'package:flutter_pecha/core/theme/app_colors.dart';
import 'package:flutter_pecha/features/learn/domain/entities/reel.dart';
import 'package:flutter_pecha/features/learn/presentation/widgets/learn_style.dart';
import 'package:flutter_pecha/features/learn/presentation/widgets/reel_description_panel.dart';
import 'package:flutter_pecha/features/learn/presentation/widgets/reel_post_info.dart';
import 'package:flutter_pecha/features/learn/presentation/widgets/reel_progress_bar.dart';
import 'package:flutter_pecha/features/learn/presentation/widgets/reel_rail.dart';

/// What the feed does when the viewer acts on a reel. The screen supplies
/// these, so sign-in prompts, sheets and navigation live in one place.
class ReelHandlers {
  const ReelHandlers({
    required this.onToggleLike,
    required this.onDoubleTapLike,
    required this.onComments,
    required this.onToggleSave,
    required this.onShare,
    required this.onMore,
    required this.onOpenSpace,
    required this.onJoin,
    required this.onFullTeaching,
  });

  final void Function(Reel reel) onToggleLike;

  /// Only ever likes. Returns false when a guest was asked to sign in, so
  /// no heart is drawn.
  final bool Function(Reel reel) onDoubleTapLike;
  final void Function(Reel reel) onComments;
  final void Function(Reel reel) onToggleSave;
  final void Function(Reel reel) onShare;
  final void Function(Reel reel) onMore;
  final void Function(Reel reel) onOpenSpace;
  final void Function(Reel reel) onJoin;

  /// Opens the source the reel was cut from (the rail's Source button).
  final void Function(Reel reel) onFullTeaching;
}

/// One page of the feed: [media] under the veils, the rail and the post
/// info, with taps, double-taps and long presses on the media area. Offsets
/// are measured from the bottom of the body (the nav's top edge), from the
/// Figma "Learn feed — Watch" frames.
class ReelChrome extends StatefulWidget {
  const ReelChrome({
    super.key,
    required this.reel,
    required this.handlers,
    required this.media,
    this.active = true,
    this.progress,
    this.aboveInfo,
    this.topRight,
    this.overlays = const [],
    this.hideInfo = false,
    this.hidePostInfo = false,
    this.cleanView = false,
    this.onCleanViewChanged,
    this.pinchOutExits = true,
    this.onTap,
    this.onLongPressStart,
    this.onLongPressEnd,
  });

  final Reel reel;
  final ReelHandlers handlers;
  final Widget media;

  /// The reel the feed is on. Its description panel closes when it stops
  /// being the one, since the panel holds the whole feed still.
  final bool active;

  /// The progress bar, 20pt in from each side, 2pt above the nav.
  final Widget? progress;

  /// Centred just above the post info (carousel dots).
  final Widget? aboveInfo;

  /// Under the top bar on the right (carousel counter).
  final Widget? topRight;

  /// Extra layers over the media and under the rail (play button, hints).
  final List<Widget> overlays;

  /// Hide the rail and post info (while scrubbing).
  final bool hideInfo;

  /// Hide only the post info (space row, caption, [aboveInfo]) and keep the
  /// rail, so its buttons still work (a paused video, whose hint sits where
  /// the caption is).
  final bool hidePostInfo;

  /// Clean view (YouTube Shorts style): only the media, the progress bar
  /// and the bottom nav show. The rail, post info, [aboveInfo], [topRight]
  /// and the veils fade out, and a minimize button bottom-right brings them
  /// back. Held by the screen, so it lasts from reel to reel.
  final bool cleanView;

  /// Asks the screen to enter (pinch in) or leave (pinch out, or the
  /// minimize button) clean view. Null: no clean view.
  final ValueChanged<bool>? onCleanViewChanged;

  /// Pinching out leaves clean view. Off on carousels, where pinching out
  /// zooms the image; the minimize button still leaves.
  final bool pinchOutExits;
  final VoidCallback? onTap;

  /// [rightEdge] is true when the press began on the right quarter.
  final void Function(bool rightEdge)? onLongPressStart;
  final VoidCallback? onLongPressEnd;

  /// Height of the feed tabs under the status bar.
  static const topBarHeight = 44.0;

  /// Two fingers closing below this share of their starting distance enter
  /// clean view; opening past [pinchOutAbove] leaves it.
  static const pinchInBelow = 0.85;
  static const pinchOutAbove = 1.15;

  @override
  State<ReelChrome> createState() => _ReelChromeState();
}

class _ReelChromeState extends State<ReelChrome> {
  /// The progress bar's gap to the nav.
  static const _progressBottom = 2.0;

  final _hearts = <_HeartBurst>[];
  int _nextHeart = 0;
  Offset? _doubleTapAt;

  /// The description panel is open (tapping the caption opens it).
  bool _descriptionOpen = false;

  void _setDescriptionOpen(bool open) {
    if (open != _descriptionOpen) setState(() => _descriptionOpen = open);
  }

  @override
  void didUpdateWidget(covariant ReelChrome oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!widget.active) _descriptionOpen = false;
  }

  /// This pinch already entered or left clean view; one change per pinch.
  bool _pinchActed = false;

  void _onPinch(double scale) {
    final change = widget.onCleanViewChanged;
    if (_pinchActed || change == null) return;
    if (!widget.cleanView && scale < ReelChrome.pinchInBelow) {
      _pinchActed = true;
      change(true);
    } else if (widget.cleanView &&
        widget.pinchOutExits &&
        scale > ReelChrome.pinchOutAbove) {
      _pinchActed = true;
      change(false);
    }
  }

  /// The pinch recognizer. It stays installed whatever [cleanView] is:
  /// removing it while the fingers that just entered clean view are still
  /// down would dispose it without [_PinchRecognizer.onEnd], leaving
  /// [_pinchActed] set and the next pinch ignored. Where a pinch out
  /// shouldn't leave, it just doesn't claim spreads.
  Map<Type, GestureRecognizerFactory> get _pinchGestures {
    if (widget.onCleanViewChanged == null) return const {};
    return {
      _PinchRecognizer: GestureRecognizerFactoryWithHandlers<_PinchRecognizer>(
        () => _PinchRecognizer(debugOwner: this),
        (recognizer) =>
            recognizer
              ..claimSpread = widget.cleanView && widget.pinchOutExits
              ..onScale = _onPinch
              ..onEnd = () => _pinchActed = false,
      ),
    };
  }

  void _doubleTap() {
    final at = _doubleTapAt;
    if (!widget.handlers.onDoubleTapLike(widget.reel) || at == null) return;
    setState(() => _hearts.add(_HeartBurst(_nextHeart++, at)));
  }

  @override
  Widget build(BuildContext context) {
    final motion = LearnMotion.of(context);
    final topInset = MediaQuery.paddingOf(context).top;
    final reel = widget.reel;
    final handlers = widget.handlers;
    final clean = widget.cleanView;
    final cleanFade = motion(clean ? LearnMotion.leave : LearnMotion.appear);
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        // While the description is open the rail, post info and progress
        // bar fade out; the page shrinks above the panel.
        final hideInfo = widget.hideInfo || clean || _descriptionOpen;
        // Faded on its own, inside [hideInfo]'s fade, so the two never stack.
        final hidePostInfo = widget.hidePostInfo;
        final page = Stack(
          fit: StackFit.expand,
          children: [
            // Taps, double-taps and long presses on the media. The media is
            // the detector's child, so a pager inside it still pages. Two
            // fingers on it pinch into or out of clean view.
            //
            // MERGE NOTE (carousel zoom): this recognizer claims two fingers
            // only when they close (pinch-in), or open on a video in clean
            // view; carousel zoom claims only when they open. On carousels
            // they split the gesture by direction and share the arena.
            // Check both together once merged.
            Positioned.fill(
              child: RawGestureDetector(
                gestures: _pinchGestures,
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: widget.onTap,
                  onDoubleTapDown: (d) => _doubleTapAt = d.localPosition,
                  onDoubleTap: _doubleTap,
                  onLongPressStart:
                      widget.onLongPressStart == null
                          ? null
                          : (d) => widget.onLongPressStart!(
                            d.localPosition.dx > width * 0.75,
                          ),
                  onLongPressEnd:
                      widget.onLongPressEnd == null
                          ? null
                          : (_) => widget.onLongPressEnd!(),
                  child: ColoredBox(
                    color: LearnStyle.background,
                    child: widget.media,
                  ),
                ),
              ),
            ),
            // Veils so white text reads over any frame; with no text over
            // the media in clean view, they go too.
            Positioned(
              left: 0,
              right: 0,
              top: 0,
              height: 150,
              child: IgnorePointer(
                child: AnimatedOpacity(
                  opacity: clean ? 0 : 1,
                  duration: cleanFade,
                  child: const DecoratedBox(
                    decoration: BoxDecoration(gradient: LearnStyle.topVeil),
                  ),
                ),
              ),
            ),
            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              // The Figma veil is 380pt and runs under the 86pt nav; this is
              // the part above it.
              height: 294,
              child: IgnorePointer(
                child: AnimatedOpacity(
                  opacity: clean ? 0 : 1,
                  duration: cleanFade,
                  child: const DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [Color(0x00000000), Color(0x9E000000)],
                      ),
                    ),
                  ),
                ),
              ),
            ),
            ...widget.overlays,
            for (final heart in _hearts)
              _HeartBurstView(
                key: ValueKey(heart.id),
                at: heart.at,
                reduced: motion.reduced,
                onDone: () => setState(() => _hearts.remove(heart)),
              ),
            if (widget.topRight case final topRight?)
              Positioned(
                top: topInset + ReelChrome.topBarHeight + 12,
                right: 16,
                child: IgnorePointer(
                  ignoring: clean,
                  child: AnimatedOpacity(
                    opacity: clean ? 0 : 1,
                    duration: cleanFade,
                    child: topRight,
                  ),
                ),
              ),
            AnimatedOpacity(
              opacity: hideInfo ? 0 : 1,
              duration: motion(
                hideInfo ? LearnMotion.leave : LearnMotion.appear,
              ),
              child: IgnorePointer(
                ignoring: hideInfo,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    Positioned(
                      right: 9, // 16pt to the icons, less the 7pt touch pad
                      bottom: 38,
                      child: ReelRail(
                        reel: reel,
                        onLike: () => handlers.onToggleLike(reel),
                        onComments: () => handlers.onComments(reel),
                        onSave: () => handlers.onToggleSave(reel),
                        onShare: () => handlers.onShare(reel),
                        onSource: () => handlers.onFullTeaching(reel),
                        onMore: () => handlers.onMore(reel),
                      ),
                    ),
                    Positioned(
                      left: 16,
                      right: 16,
                      bottom: 20,
                      child: AnimatedOpacity(
                        key: const ValueKey('reel-post-info-fade'),
                        opacity: hidePostInfo ? 0 : 1,
                        duration: motion(
                          hidePostInfo ? LearnMotion.leave : LearnMotion.appear,
                        ),
                        child: IgnorePointer(
                          ignoring: hidePostInfo,
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              if (widget.aboveInfo case final above?) ...[
                                Center(child: above),
                                const SizedBox(height: 14),
                              ],
                              SizedBox(
                                // 290pt in a 390pt frame: clear of the rail.
                                width: (width - 100).clamp(0.0, 290.0),
                                child: ReelPostInfo(
                                  reel: reel,
                                  onOpenSpace: () => handlers.onOpenSpace(reel),
                                  onJoin: () => handlers.onJoin(reel),
                                  onOpenDescription:
                                      () => _setDescriptionOpen(true),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            if (widget.progress case final progress?)
              Positioned(
                left: 20,
                right: 20,
                bottom: _progressBottom,
                child: AnimatedOpacity(
                  opacity: _descriptionOpen ? 0 : 1,
                  duration: motion(
                    _descriptionOpen ? LearnMotion.leave : LearnMotion.appear,
                  ),
                  child: progress,
                ),
              ),
            if (widget.onCleanViewChanged case final change?)
              Positioned(
                // A 44pt target, its icon 16pt in from the right, sitting
                // 4pt above the progress bar's touch strip so a scrub from
                // the bar's right end never lands on it.
                right: 6,
                bottom: _progressBottom + ReelProgressBar.height + 4,
                child: IgnorePointer(
                  ignoring: !clean,
                  child: AnimatedOpacity(
                    opacity: clean ? 1 : 0,
                    duration: motion(
                      clean ? LearnMotion.appear : LearnMotion.leave,
                    ),
                    child: _CleanViewExit(
                      visible: clean,
                      onTap: () => change(false),
                    ),
                  ),
                ),
              ),
          ],
        );
        return ReelDescriptionStage(
          open: _descriptionOpen,
          onOpenChanged: _setDescriptionOpen,
          reel: reel,
          onOpenSpace: () => handlers.onOpenSpace(reel),
          onJoin: () => handlers.onJoin(reel),
          child: page,
        );
      },
    );
  }
}

/// The minimize button shown in clean view (YouTube Shorts' corners-in).
class _CleanViewExit extends StatelessWidget {
  const _CleanViewExit({required this.visible, required this.onTap});

  final bool visible;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      // Hidden from screen readers while it can't be tapped.
      excludeSemantics: !visible,
      label: visible ? context.l10n.learn_clean_view_exit : null,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: const SizedBox.square(
          dimension: 44,
          child: Center(
            child: Icon(
              AppAssets.cornersIn,
              size: 24,
              color: Colors.white,
              shadows: LearnStyle.shadow,
            ),
          ),
        ),
      ),
    );
  }
}

/// Two-finger pinch on the media. Reports the distance between the first
/// two fingers as a share of where they started ([onScale]) until a finger
/// lifts, then [onEnd] once all are up.
///
/// It claims the gesture only once two fingers have closed by [_slop] (or,
/// with [claimSpread], opened by it). That's under the pagers' 18pt drag
/// slop, so a pinch doesn't scroll the feed, and it leaves spreads to
/// carousel pinch-to-zoom, which claims only when fingers open. It never
/// claims with one finger and steps aside as a lone finger lifts, so taps,
/// double-taps and swipes work as before.
class _PinchRecognizer extends OneSequenceGestureRecognizer {
  _PinchRecognizer({super.debugOwner});

  /// How far two fingers move together (or apart) before this claims them.
  static const _slop = 8.0;

  ValueChanged<double>? onScale;
  VoidCallback? onEnd;

  /// Also claim fingers moving apart (pinching out of clean view).
  bool claimSpread = false;

  final _points = <int, Offset>{};
  bool _claimed = false;
  double? _startSpan;

  double get _span {
    final points = _points.values.take(2).toList();
    return (points[0] - points[1]).distance;
  }

  @override
  void addAllowedPointer(PointerDownEvent event) {
    super.addAllowedPointer(event);
    _points[event.pointer] = event.position;
    if (!_claimed && _startSpan == null && _points.length >= 2) {
      final span = _span;
      _startSpan = span > 0 ? span : null;
    }
  }

  @override
  void handleEvent(PointerEvent event) {
    if (event is PointerMoveEvent) {
      _points[event.pointer] = event.position;
      final start = _startSpan;
      if (start != null && _points.length >= 2) {
        final span = _span;
        if (!_claimed &&
            (start - span > _slop || (claimSpread && span - start > _slop))) {
          _claimed = true;
          resolve(GestureDisposition.accepted);
        }
        if (_claimed) onScale?.call(span / start);
      }
    } else if (event is PointerUpEvent || event is PointerCancelEvent) {
      _points.remove(event.pointer);
      // Lifting a finger ends the pinch's scale.
      _startSpan = null;
      // A lone finger: give the tap to the tap recognizers. This runs before
      // the arena is swept on pointer up.
      if (!_claimed) resolvePointer(event.pointer, GestureDisposition.rejected);
    }
    stopTrackingIfPointerNoLongerDown(event);
  }

  @override
  void rejectGesture(int pointer) {
    _points.remove(pointer);
    stopTrackingPointer(pointer);
  }

  @override
  void didStopTrackingLastPointer(int pointer) {
    final claimed = _claimed;
    _claimed = false;
    _startSpan = null;
    _points.clear();
    if (claimed) onEnd?.call();
  }

  @override
  String get debugDescription => 'reel pinch';
}

class _HeartBurst {
  _HeartBurst(this.id, this.at);
  final int id;
  final Offset at;
}

/// The double-tap heart (Figma L4, 124pt): pops in where the finger landed,
/// holds, then floats up and fades.
class _HeartBurstView extends StatefulWidget {
  const _HeartBurstView({
    super.key,
    required this.at,
    required this.reduced,
    required this.onDone,
  });

  final Offset at;
  final bool reduced;
  final VoidCallback onDone;

  @override
  State<_HeartBurstView> createState() => _HeartBurstViewState();
}

class _HeartBurstViewState extends State<_HeartBurstView>
    with SingleTickerProviderStateMixin {
  static const _size = 124.0;
  late final AnimationController _controller;

  // 0–250ms pop in, 250–500ms hold, 500–800ms float up and fade.
  late final Animation<double> _scale = TweenSequence([
    TweenSequenceItem(
      tween: Tween(
        begin: 0.6,
        end: 1.1,
      ).chain(CurveTween(curve: LearnMotion.enter)),
      weight: 20,
    ),
    TweenSequenceItem(
      tween: Tween(
        begin: 1.1,
        end: 1.0,
      ).chain(CurveTween(curve: LearnMotion.inOut)),
      weight: 11,
    ),
    TweenSequenceItem(tween: ConstantTween(1.0), weight: 69),
  ]).animate(_controller);

  late final Animation<double> _fade = CurvedAnimation(
    parent: _controller,
    curve: const Interval(0.625, 1, curve: LearnMotion.exit),
  );

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      // Reduced motion: shown, then gone, with no movement.
      duration: Duration(milliseconds: widget.reduced ? 500 : 800),
    )..forward().whenComplete(widget.onDone);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Positioned(
      left: widget.at.dx - _size / 2,
      top: widget.at.dy - _size / 2,
      child: IgnorePointer(
        child: AnimatedBuilder(
          animation: _controller,
          builder: (context, child) {
            final fade = widget.reduced ? 0.0 : _fade.value;
            return Transform.translate(
              offset: Offset(0, -40 * fade),
              child: Transform.scale(
                scale: widget.reduced ? 1 : _scale.value,
                child: Opacity(
                  opacity:
                      widget.reduced
                          ? (_controller.value < 0.9 ? 1 : 0)
                          : 1 - fade,
                  child: child,
                ),
              ),
            );
          },
          child: const Icon(
            AppAssets.heartFill,
            size: _size,
            color: AppColors.primary,
            shadows: [Shadow(color: Color(0x40000000), blurRadius: 12)],
          ),
        ),
      ),
    );
  }
}
