import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_pecha/core/extensions/context_ext.dart';
import 'package:flutter_pecha/core/utils/tibetan_numerals.dart';
import 'package:flutter_pecha/core/widgets/cached_network_image_widget.dart';
import 'package:flutter_pecha/features/learn/domain/entities/reel.dart';
import 'package:flutter_pecha/features/learn/presentation/providers/reel_events.dart';
import 'package:flutter_pecha/features/learn/presentation/utils/reel_wakelock.dart';
import 'package:flutter_pecha/features/learn/presentation/widgets/learn_style.dart';
import 'package:flutter_pecha/features/learn/presentation/widgets/reel_chrome.dart';
import 'package:flutter_pecha/features/learn/presentation/widgets/reel_media_fit.dart';
import 'package:flutter_pecha/features/learn/presentation/widgets/reel_zoomable_image.dart';

/// An image carousel (Figma L3): swipe sideways through 1–10 images, with the
/// "2/6" counter under the tabs and dots over the post info. All slides
/// share the first image's shape. Pinch an image to zoom it
/// ([ReelZoomableImage]).
class ReelCarouselPage extends StatefulWidget {
  const ReelCarouselPage({
    super.key,
    required this.reel,
    required this.active,
    required this.visible,
    required this.autoAdvance,
    required this.handlers,
    required this.events,
    required this.onFinished,
    this.cleanView = false,
    this.onCleanViewChanged,
  });

  final Reel reel;

  /// The reel the feed is on.
  final bool active;

  /// Nothing covers the tab; a pushed page pauses the view, keeping it.
  final bool visible;
  final bool autoAdvance;
  final ReelHandlers handlers;
  final ReelEventsQueue events;

  /// The last slide has been shown for [lastSlideHold], with [autoAdvance]
  /// on.
  final VoidCallback onFinished;

  /// Clean view is on (see [ReelChrome.cleanView]); held by the screen.
  final bool cleanView;
  final ValueChanged<bool>? onCleanViewChanged;

  static const lastSlideHold = Duration(seconds: 4);

  @override
  State<ReelCarouselPage> createState() => _ReelCarouselPageState();
}

class _ReelCarouselPageState extends State<ReelCarouselPage>
    with WidgetsBindingObserver {
  final _pages = PageController();
  int _index = 0;
  ReelViewSession? _session;
  Timer? _advance;

  /// The last slide counts as seen after [ReelViewSession.engagedAfter] on
  /// it, so a quick swipe past a one-image reel isn't a completed view.
  Timer? _dwell;

  List<ReelImage> get _images => widget.reel.images;

  /// The app is in the foreground; background time isn't viewing time.
  bool _appActive = true;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _sync();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final active = state == AppLifecycleState.resumed;
    if (active == _appActive) return;
    _appActive = active;
    _sync();
  }

  @override
  void didUpdateWidget(covariant ReelCarouselPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.active != widget.active ||
        oldWidget.visible != widget.visible ||
        oldWidget.autoAdvance != widget.autoAdvance) {
      _sync();
    }
  }

  bool get _watching => widget.active && widget.visible && _appActive;

  void _sync() {
    if (widget.active) {
      _session ??= ReelViewSession(
        reelId: widget.reel.id,
        queue: widget.events,
      );
    } else {
      _session?.end();
      _session = null;
    }
    if (_watching) {
      _session?.resume();
      _onSlide(_index);
    } else {
      _session?.pause();
      _cancelAdvance();
      _dwell?.cancel();
    }
  }

  /// With nobody touching the screen it would sleep before a run of
  /// carousels had moved on, so it stays on while this one waits to.
  void _cancelAdvance() {
    _advance?.cancel();
    _advance = null;
    ReelWakelock.release(this);
  }

  void _onSlide(int index) {
    if (index != _index) setState(() => _index = index);
    final session = _session;
    _cancelAdvance();
    _dwell?.cancel();
    if (session == null || !_watching) return;
    if (index >= 1) session.markEngaged();
    if (index == _images.length - 1) {
      _dwell = Timer(ReelViewSession.engagedAfter, session.markCompleted);
      _scheduleAdvance();
    }
  }

  void _scheduleAdvance() {
    if (!widget.autoAdvance ||
        _zooming ||
        !_watching ||
        _session == null ||
        _index != _images.length - 1) {
      return;
    }
    ReelWakelock.hold(this);
    _advance = Timer(ReelCarouselPage.lastSlideHold, () {
      // On the last reel there's nowhere to go; let the screen sleep.
      _cancelAdvance();
      widget.onFinished();
    });
  }

  /// An image is lifted to zoom; the feed doesn't move on under it.
  bool _zooming = false;

  void _onZoomStart() {
    _zooming = true;
    _cancelAdvance();
  }

  /// The last slide's hold starts again once the image is back.
  void _onZoomEnd() {
    _zooming = false;
    _cancelAdvance();
    _scheduleAdvance();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _cancelAdvance();
    _dwell?.cancel();
    _session?.end();
    _pages.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final images = _images;
    final ratio = images.first.aspectRatio;
    final l10n = context.l10n;
    final many = images.length > 1;
    var counter = '${_index + 1}/${images.length}';
    if (context.isTibetanLocale) counter = toTibetanDigits(counter);

    return ReelChrome(
      reel: widget.reel,
      active: widget.active,
      handlers: ReelHandlers(
        onToggleLike: widget.handlers.onToggleLike,
        onDoubleTapLike: widget.handlers.onDoubleTapLike,
        onComments: widget.handlers.onComments,
        onToggleSave: widget.handlers.onToggleSave,
        onShare: widget.handlers.onShare,
        onMore: widget.handlers.onMore,
        onOpenSpace: widget.handlers.onOpenSpace,
        onJoin: widget.handlers.onJoin,
        onFullTeaching: (reel) {
          _session?.fullTeachingTapped();
          widget.handlers.onFullTeaching(reel);
        },
      ),
      media: PageView.builder(
        controller: _pages,
        itemCount: images.length,
        onPageChanged: _onSlide,
        itemBuilder: (context, i) {
          final image = images[i];
          return Semantics(
            image: true,
            label:
                image.altText ?? l10n.learn_image_label(i + 1, images.length),
            child: ReelZoomableImage(
              onZoomStart: _onZoomStart,
              onZoomEnd: _onZoomEnd,
              child: ReelMediaFit(
                aspectRatio: ratio,
                child: CachedNetworkImageWidget(imageUrl: image.url),
              ),
            ),
          );
        },
      ),
      cleanView: widget.cleanView,
      onCleanViewChanged: widget.onCleanViewChanged,
      // Pinching out on a carousel is for zooming the image, so only the
      // minimize button leaves clean view here. MERGE NOTE: the chrome
      // claims only closing fingers, zoom only opening ones; see the note in
      // ReelChrome's build.
      pinchOutExits: false,
      topRight: many ? LearnPill(label: counter) : null,
      aboveInfo: many ? _Dots(count: images.length, index: _index) : null,
    );
  }
}

/// Figma "Learn / Carousel dots": 6pt dots at 50% white, the current one
/// 8pt solid, 6pt apart.
class _Dots extends StatelessWidget {
  const _Dots({required this.count, required this.index});

  final int count;
  final int index;

  @override
  Widget build(BuildContext context) {
    final motion = LearnMotion.of(context);
    return ExcludeSemantics(
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (var i = 0; i < count; i++)
            Padding(
              padding: EdgeInsets.only(left: i == 0 ? 0 : 6),
              child: AnimatedContainer(
                duration: motion(LearnMotion.appear),
                curve: LearnMotion.inOut,
                width: i == index ? 8 : 6,
                height: i == index ? 8 : 6,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: i == index ? Colors.white : const Color(0x80FFFFFF),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
