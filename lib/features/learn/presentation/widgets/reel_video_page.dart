import 'package:flutter/material.dart';
import 'package:flutter_pecha/core/constants/app_assets.dart';
import 'package:flutter_pecha/core/extensions/context_ext.dart';
import 'package:flutter_pecha/core/utils/app_logger.dart';
import 'package:flutter_pecha/core/widgets/cached_network_image_widget.dart';
import 'package:flutter_pecha/features/learn/domain/entities/reel.dart';
import 'package:flutter_pecha/features/learn/presentation/providers/reel_events.dart';
import 'package:flutter_pecha/features/learn/presentation/utils/reel_wakelock.dart';
import 'package:flutter_pecha/features/learn/presentation/widgets/learn_style.dart';
import 'package:flutter_pecha/features/learn/presentation/widgets/reel_chrome.dart';
import 'package:flutter_pecha/features/learn/presentation/widgets/reel_media_fit.dart';
import 'package:flutter_pecha/features/learn/presentation/widgets/reel_progress_bar.dart';
import 'package:video_player/video_player.dart';

/// A video reel. Plays only while it is the visible reel and the feed is on
/// screen ([active]); loops unless [autoAdvance] is on. HLS first, the MP4
/// if HLS won't open. The feed keeps at most three of these alive (the
/// visible one and its neighbours), so at most three players exist.
class ReelVideoPage extends StatefulWidget {
  const ReelVideoPage({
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

  /// Nothing covers the tab (a pushed page or the sign-in sheet pauses the
  /// reel but keeps its place and its view going).
  final bool visible;
  final bool autoAdvance;
  final ReelHandlers handlers;
  final ReelEventsQueue events;

  /// The video ended with [autoAdvance] on.
  final VoidCallback onFinished;

  /// Clean view is on (see [ReelChrome.cleanView]); held by the screen.
  final bool cleanView;
  final ValueChanged<bool>? onCleanViewChanged;

  @override
  State<ReelVideoPage> createState() => _ReelVideoPageState();
}

class _ReelVideoPageState extends State<ReelVideoPage>
    with WidgetsBindingObserver {
  final _logger = AppLogger('ReelVideoPage');
  VideoPlayerController? _controller;
  bool _failed = false;

  /// The viewer tapped pause; cleared when the reel leaves the screen.
  bool _userPaused = false;
  bool _scrubbing = false;
  bool _wasPlayingBeforeScrub = false;
  bool _fast = false;
  Duration _lastPosition = Duration.zero;
  bool _finishedReported = false;
  ReelViewSession? _session;

  ReelVideo get _video => widget.reel.video!;

  /// The app is in the foreground. In the background the player pauses
  /// itself; the view session pauses too, so that time isn't watch time.
  bool _appActive = true;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _open();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final active = state == AppLifecycleState.resumed;
    if (active == _appActive) return;
    _appActive = active;
    _sync();
  }

  /// Which of [_sources] the player is on.
  int _source = 0;

  List<(String, VideoFormat?)> get _sources => [
    if (_video.hlsUrl case final hls?) (hls, VideoFormat.hls),
    if (_video.mp4Url case final mp4?) (mp4, null),
  ];

  /// Opens the first source that works, trying them in order from [from];
  /// [startAt] is where a source that failed mid-play had got to.
  Future<void> _open({int from = 0, Duration startAt = Duration.zero}) async {
    final sources = _sources;
    for (var i = from; i < sources.length; i++) {
      final (url, format) = sources[i];
      final controller = VideoPlayerController.networkUrl(
        Uri.parse(url),
        formatHint: format,
      );
      try {
        await controller.initialize();
      } catch (e) {
        _logger.warning('Could not open ${widget.reel.id} from $url: $e');
        await controller.dispose();
        continue;
      }
      if (!mounted) {
        await controller.dispose();
        return;
      }
      await controller.setLooping(!widget.autoAdvance);
      if (startAt > Duration.zero) await controller.seekTo(startAt);
      // A fast swipe can close the page during those awaits too.
      if (!mounted) {
        await controller.dispose();
        return;
      }
      _source = i;
      controller.addListener(_onTick);
      setState(() => _controller = controller);
      _sync();
      return;
    }
    if (mounted) setState(() => _failed = true);
  }

  /// The stream failed after it had opened (a later HLS segment, say), which
  /// leaves the player stopped for good. Drops it and goes on from the same
  /// place with the sources after it (the MP4); with none left, the reel
  /// shows as failed.
  Future<void> _recover(VideoPlayerController failed) async {
    _logger.warning(
      'Playback of ${widget.reel.id} failed: ${failed.value.errorDescription}',
    );
    failed.removeListener(_onTick);
    final at = _lastPosition;
    setState(() => _controller = null);
    ReelWakelock.release(this);
    _session?.pause();
    await failed.dispose();
    if (mounted) await _open(from: _source + 1, startAt: at);
  }

  @override
  void didUpdateWidget(covariant ReelVideoPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.autoAdvance != widget.autoAdvance) {
      _controller?.setLooping(!widget.autoAdvance);
    }
    if (oldWidget.active != widget.active) {
      if (!widget.active) _userPaused = false;
    }
    if (oldWidget.active != widget.active ||
        oldWidget.visible != widget.visible) {
      if (!widget.active || !widget.visible) _setFast(false);
      _sync();
    }
  }

  bool get _shouldPlay =>
      widget.active &&
      widget.visible &&
      _appActive &&
      !_userPaused &&
      !_scrubbing;

  /// Starts or stops playback and the view session to match [_shouldPlay].
  void _sync() {
    final controller = _controller;
    if (widget.active) {
      _session ??= ReelViewSession(
        reelId: widget.reel.id,
        queue: widget.events,
      );
    } else {
      _session?.end();
      _session = null;
    }
    if (controller == null) return;
    if (_shouldPlay) {
      if (!controller.value.isPlaying) controller.play();
      _session?.resume();
      ReelWakelock.hold(this);
    } else {
      ReelWakelock.release(this);
      if (controller.value.isPlaying) controller.pause();
      _session?.pause();
      if (!widget.active) {
        // Coming back to a reel starts it over.
        controller.seekTo(Duration.zero);
        _finishedReported = false;
      }
    }
  }

  void _onTick() {
    final controller = _controller;
    if (controller == null || !mounted) return;
    final value = controller.value;
    if (value.hasError) {
      _recover(controller);
      return;
    }
    final duration = value.duration;
    final position = value.position;

    // A loop wrapping back to the start counts as watching to the end.
    final wrapped =
        duration > Duration.zero &&
        _lastPosition > duration - const Duration(milliseconds: 700) &&
        position < const Duration(seconds: 1);
    if (wrapped || value.isCompleted) _session?.markCompleted();
    // Ended with nowhere to go (auto-advance on the last reel): the screen
    // may sleep. Playing again holds it again.
    if (value.isCompleted) ReelWakelock.release(this);
    _session?.tick();
    _lastPosition = position;

    if (value.isCompleted &&
        widget.autoAdvance &&
        widget.active &&
        widget.visible &&
        !_finishedReported) {
      _finishedReported = true;
      widget.onFinished();
    }
    setState(() {});
  }

  void _togglePause() {
    setState(() => _userPaused = !_userPaused);
    _sync();
  }

  void _setFast(bool fast) {
    if (_fast == fast) return;
    _fast = fast;
    _controller?.setPlaybackSpeed(fast ? 2 : 1);
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    ReelWakelock.release(this);
    _session?.end();
    _controller
      ?..removeListener(_onTick)
      ..dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final controller = _controller;
    final ready = controller != null && controller.value.isInitialized;
    final paused = ready && _userPaused && !_scrubbing;
    final motion = LearnMotion.of(context);
    final l10n = context.l10n;

    final media = Stack(
      fit: StackFit.expand,
      children: [
        if (_video.coverUrl case final cover?)
          ReelMediaFit(
            aspectRatio: _aspectRatio(controller),
            child: CachedNetworkImageWidget(imageUrl: cover),
          ),
        if (ready)
          ReelMediaFit(
            aspectRatio: controller.value.aspectRatio,
            child: VideoPlayer(controller),
          ),
        if (_failed)
          const Center(
            child: Icon(
              AppAssets.monitorPlay,
              size: 48,
              color: LearnStyle.hintText,
            ),
          ),
      ],
    );

    return ReelChrome(
      reel: widget.reel,
      handlers: _handlersWithEvents,
      media: media,
      active: widget.active,
      // Scrubbing clears the rail and post info. Paused, only the post info
      // steps aside, as the hint and the seek bar's time sit where the space
      // row and caption are; the rail stays, so a paused reel can still be
      // liked, shared or opened at its source.
      hideInfo: _scrubbing,
      hidePostInfo: paused,
      cleanView: widget.cleanView,
      onCleanViewChanged: widget.onCleanViewChanged,
      onTap: ready ? _togglePause : null,
      onLongPressStart: ready ? (rightEdge) => _setFast(rightEdge) : null,
      onLongPressEnd: ready ? () => _setFast(false) : null,
      progress:
          ready
              ? ReelProgressBar(
                position: controller.value.position,
                duration: controller.value.duration,
                expanded: paused,
                onScrubStart: () {
                  _wasPlayingBeforeScrub = !_userPaused;
                  setState(() => _scrubbing = true);
                  _sync();
                },
                onScrub: (to) => controller.seekTo(to),
                onScrubEnd: (to) async {
                  await controller.seekTo(to);
                  if (!mounted) return;
                  setState(() {
                    _scrubbing = false;
                    _userPaused = !_wasPlayingBeforeScrub;
                  });
                  _sync();
                },
              )
              : null,
      overlays: [
        // Paused: dim, play button and the gesture hint (Figma L2).
        IgnorePointer(
          child: AnimatedOpacity(
            opacity: paused ? 1 : 0,
            duration: motion(paused ? LearnMotion.appear : LearnMotion.leave),
            curve: paused ? LearnMotion.enter : LearnMotion.exit,
            child: const ColoredBox(color: LearnStyle.pauseDim),
          ),
        ),
        Center(
          child: IgnorePointer(
            ignoring: !paused,
            child: AnimatedScale(
              scale: paused ? 1 : 0.95,
              duration: motion(paused ? LearnMotion.appear : LearnMotion.leave),
              curve: paused ? LearnMotion.enter : LearnMotion.exit,
              child: AnimatedOpacity(
                opacity: paused ? 1 : 0,
                duration: motion(
                  paused ? LearnMotion.appear : LearnMotion.leave,
                ),
                child: Semantics(
                  button: true,
                  label: l10n.learn_play,
                  child: GestureDetector(
                    onTap: _togglePause,
                    child: const SizedBox.square(
                      dimension: 76,
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          color: LearnStyle.scrim,
                          shape: BoxShape.circle,
                        ),
                        // Phosphor's play glyph is already optically
                        // centred in its box (the triangle's centroid sits
                        // on the box centre), so it needs no nudge.
                        child: Icon(
                          AppAssets.play,
                          size: 36,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
        Positioned(
          left: 16,
          right: 16,
          bottom: 64,
          child: IgnorePointer(
            child: AnimatedOpacity(
              opacity: paused ? 1 : 0,
              duration: motion(paused ? LearnMotion.appear : LearnMotion.leave),
              child: Text(
                l10n.learn_scrub_hint,
                textAlign: TextAlign.center,
                style: LearnStyle.railLabel(
                  context,
                ).copyWith(color: LearnStyle.hintText),
              ),
            ),
          ),
        ),
        // Held on the right edge: 2x.
        Positioned(
          top: MediaQuery.paddingOf(context).top + ReelChrome.topBarHeight + 12,
          left: 0,
          right: 0,
          child: IgnorePointer(
            child: Center(
              child: AnimatedOpacity(
                opacity: _fast ? 1 : 0,
                duration: motion(
                  _fast ? LearnMotion.appear : LearnMotion.leave,
                ),
                child: LearnPill(label: l10n.learn_speed_2x),
              ),
            ),
          ),
        ),
      ],
    );
  }

  ReelHandlers get _handlersWithEvents {
    final h = widget.handlers;
    return ReelHandlers(
      onToggleLike: h.onToggleLike,
      onDoubleTapLike: h.onDoubleTapLike,
      onComments: h.onComments,
      onToggleSave: h.onToggleSave,
      onShare: h.onShare,
      onMore: h.onMore,
      onOpenSpace: h.onOpenSpace,
      onJoin: h.onJoin,
      onFullTeaching: (reel) {
        _session?.fullTeachingTapped();
        h.onFullTeaching(reel);
      },
    );
  }

  double? _aspectRatio(VideoPlayerController? controller) {
    if (controller != null && controller.value.isInitialized) {
      return controller.value.aspectRatio;
    }
    final w = _video.width;
    final h = _video.height;
    return (w != null && h != null && h > 0) ? w / h : null;
  }
}
