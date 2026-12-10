import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter_pecha/core/constants/app_assets.dart';
import 'package:flutter_pecha/core/extensions/context_ext.dart';
import 'package:flutter_pecha/core/l10n/intl_format_locale.dart';
import 'package:flutter_pecha/core/utils/tibetan_numerals.dart';
import 'package:flutter_pecha/core/utils/url_opener.dart';
import 'package:flutter_pecha/features/group_chat/presentation/utils/chat_link_spans.dart';
import 'package:flutter_pecha/features/learn/domain/entities/reel.dart';
import 'package:flutter_pecha/features/learn/presentation/widgets/learn_style.dart';
import 'package:flutter_pecha/features/learn/presentation/widgets/reel_post_info.dart';
import 'package:flutter_pecha/features/learn/presentation/widgets/reel_rail.dart';
import 'package:intl/intl.dart';

/// Tells the Learn screen whether a reel's description panel is open, so it
/// can stop the feed paging and hide the feed tabs while it is.
class ReelDescriptionHost extends InheritedWidget {
  const ReelDescriptionHost({
    super.key,
    required this.onChanged,
    required super.child,
  });

  final ValueChanged<bool> onChanged;

  static ValueChanged<bool>? maybeOf(BuildContext context) =>
      context.getInheritedWidgetOfExactType<ReelDescriptionHost>()?.onChanged;

  @override
  bool updateShouldNotify(ReelDescriptionHost oldWidget) => false;
}

/// The YouTube Shorts description view around one reel page ([child]).
/// While [open], the page shrinks, keeping its shape, into the top of the
/// screen, and a dark panel with the reel's description slides up over the
/// lower 60%. The page is never remounted, so a video keeps playing and a
/// carousel keeps its slide. The X, dragging down, or a tap on the shrunken
/// page closes it through [onOpenChanged].
class ReelDescriptionStage extends StatefulWidget {
  const ReelDescriptionStage({
    super.key,
    required this.open,
    required this.onOpenChanged,
    required this.reel,
    required this.onOpenSpace,
    required this.onJoin,
    required this.child,
  });

  final bool open;
  final ValueChanged<bool> onOpenChanged;
  final Reel reel;
  final VoidCallback onOpenSpace;
  final VoidCallback onJoin;
  final Widget child;

  /// Share of the page the panel covers.
  static const panelShare = 0.6;

  static const openDuration = Duration(milliseconds: 320);
  static const closeDuration = Duration(milliseconds: 260);

  @override
  State<ReelDescriptionStage> createState() => _ReelDescriptionStageState();
}

class _ReelDescriptionStageState extends State<ReelDescriptionStage>
    with SingleTickerProviderStateMixin {
  late final AnimationController _t = AnimationController(
    vsync: this,
    value: widget.open ? 1 : 0,
  )..addListener(_sync);

  /// The X; focused when the panel opens.
  final _closeFocus = FocusNode(debugLabel: 'reel description close');

  /// What the host was last told.
  bool _toldOpen = false;
  ValueChanged<bool>? _host;
  double _panelHeight = 1;

  /// Any of the panel is on screen, or it is meant to be open. The feed
  /// stays locked until the page is full size and nothing asks to reopen.
  bool get _shown => widget.open || _t.value > 0;

  @override
  void initState() {
    super.initState();
    _sync();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _host = ReelDescriptionHost.maybeOf(context);
  }

  @override
  void didUpdateWidget(covariant ReelDescriptionStage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.open != widget.open) {
      final motion = LearnMotion.of(context);
      if (widget.open) {
        _t.animateTo(
          1,
          duration: motion(ReelDescriptionStage.openDuration),
          curve: LearnMotion.enter,
        );
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted && widget.open) _closeFocus.requestFocus();
        });
      } else {
        _t.animateBack(
          0,
          duration: motion(ReelDescriptionStage.closeDuration),
          curve: LearnMotion.inOut,
        );
        if (_closeFocus.hasFocus) _closeFocus.unfocus();
      }
    }
    // Also when the animation had nothing left to do (dragged all the way
    // down, then let go): it sends no update of its own.
    _sync();
  }

  void _sync() => _tell(_shown);

  void _tell(bool open) {
    if (_toldOpen == open) return;
    _toldOpen = open;
    final host = _host;
    if (host == null) return;
    // Never during a build: the host rebuilds the feed.
    if (SchedulerBinding.instance.schedulerPhase ==
        SchedulerPhase.persistentCallbacks) {
      SchedulerBinding.instance.addPostFrameCallback((_) => host(open));
    } else {
      host(open);
    }
  }

  @override
  void dispose() {
    // Gone while open (the feed refreshed under it): free the feed.
    if (_toldOpen) {
      final host = _host;
      if (host != null) {
        SchedulerBinding.instance.addPostFrameCallback((_) => host(false));
      }
    }
    _t.dispose();
    _closeFocus.dispose();
    super.dispose();
  }

  void _close() {
    if (widget.open) {
      widget.onOpenChanged(false);
    } else {
      _settle(close: true);
    }
  }

  void _drag(double dy) {
    if (_t.isAnimating) _t.stop();
    _t.value = (_t.value - dy / _panelHeight).clamp(0.0, 1.0);
  }

  void _dragEnd(double velocity) {
    final close = velocity > 700 || (velocity > -700 && _t.value < 0.7);
    if (close == widget.open) {
      // Caught mid-animation and sent the other way: the owner decides.
      widget.onOpenChanged(!close);
    } else {
      _settle(close: close);
    }
  }

  void _settle({required bool close}) {
    final motion = LearnMotion.of(context);
    if (close) {
      _t.animateBack(
        0,
        duration: motion(ReelDescriptionStage.closeDuration),
        curve: LearnMotion.inOut,
      );
    } else {
      _t.animateTo(
        1,
        duration: motion(LearnMotion.resize),
        curve: LearnMotion.enter,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final topInset = MediaQuery.paddingOf(context).top;
    return LayoutBuilder(
      builder: (context, constraints) {
        final height = constraints.maxHeight;
        final panelHeight = height * ReelDescriptionStage.panelShare;
        _panelHeight = panelHeight == 0 ? 1 : panelHeight;
        // The page shrinks to fit between the status bar and the panel.
        final shrunk = ((height - panelHeight - topInset) / height).clamp(
          0.1,
          1.0,
        );
        return AnimatedBuilder(
          animation: _t,
          child: widget.child,
          builder: (context, page) {
            final t = _t.value;
            final shown = _shown;
            final scale = 1 - (1 - shrunk) * t;
            // The same four children open or closed, so the page under the
            // Transform is never torn down.
            return Stack(
              fit: StackFit.expand,
              children: [
                const ColoredBox(color: LearnStyle.background),
                Transform(
                  alignment: Alignment.topCenter,
                  transform: Matrix4.translationValues(0, topInset * t, 0)
                    ..multiply(Matrix4.diagonal3Values(scale, scale, 1)),
                  child: page,
                ),
                // Over the shrunken page: a tap or a drag down closes. Screen
                // readers use the X instead.
                Positioned(
                  left: 0,
                  right: 0,
                  top: 0,
                  bottom: panelHeight * t,
                  child: IgnorePointer(
                    ignoring: !shown,
                    child: ExcludeSemantics(
                      child: GestureDetector(
                        key: const ValueKey('reel-description-scrim'),
                        behavior: HitTestBehavior.opaque,
                        onTap: _close,
                        onVerticalDragUpdate: (d) => _drag(d.delta.dy),
                        onVerticalDragEnd:
                            (d) => _dragEnd(d.primaryVelocity ?? 0),
                      ),
                    ),
                  ),
                ),
                Positioned(
                  left: 0,
                  right: 0,
                  bottom: 0,
                  height: panelHeight,
                  child: Offstage(
                    offstage: !shown,
                    child: Transform.translate(
                      offset: Offset(0, panelHeight * (1 - t)),
                      // Modal for screen readers: the page behind is
                      // hidden and the panel is announced as a new screen.
                      child: BlockSemantics(
                        child: ReelDescriptionPanel(
                          reel: widget.reel,
                          onOpenSpace: widget.onOpenSpace,
                          onJoin: widget.onJoin,
                          onClose: _close,
                          onDrag: _drag,
                          onDragEnd: _dragEnd,
                          closeFocusNode: _closeFocus,
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            );
          },
        );
      },
    );
  }
}

const _panelColor = Color(0xFF181818);
const _handleColor = Color(0x66FFFFFF);

/// The panel itself: drag handle, title and X, the space row, the stats and
/// the whole caption.
class ReelDescriptionPanel extends StatefulWidget {
  const ReelDescriptionPanel({
    super.key,
    required this.reel,
    required this.onOpenSpace,
    required this.onJoin,
    required this.onClose,
    required this.onDrag,
    required this.onDragEnd,
    this.closeFocusNode,
  });

  final Reel reel;
  final VoidCallback onOpenSpace;
  final VoidCallback onJoin;
  final VoidCallback onClose;

  /// The finger moved down by this much (negative: up).
  final ValueChanged<double> onDrag;

  /// The drag ended at this downward velocity.
  final ValueChanged<double> onDragEnd;

  /// For the X, so it can take focus when the panel opens.
  final FocusNode? closeFocusNode;

  @override
  State<ReelDescriptionPanel> createState() => _ReelDescriptionPanelState();
}

class _ReelDescriptionPanelState extends State<ReelDescriptionPanel> {
  /// The caption, scrolled to its top, is being pulled down.
  bool _pulling = false;

  bool _onScroll(ScrollNotification n) {
    if (n is OverscrollNotification && n.dragDetails != null) {
      if (n.overscroll < 0 || _pulling) {
        _pulling = true;
        widget.onDrag(-n.overscroll);
      }
    } else if (n is ScrollUpdateNotification && _pulling) {
      // Pushed back up past where the pull began.
      _pulling = false;
      widget.onDragEnd(-1000);
    } else if (n is ScrollEndNotification && _pulling) {
      _pulling = false;
      widget.onDragEnd(n.dragDetails?.primaryVelocity ?? 0);
    }
    // Kept from the feed's pager and pull-to-refresh.
    return true;
  }

  @override
  Widget build(BuildContext context) {
    final reel = widget.reel;
    final caption = reel.caption.trim();
    final title = caption
        .split('\n')
        .firstWhere((line) => line.trim().isNotEmpty, orElse: () => '');
    final base = Theme.of(context).textTheme.bodyMedium ?? const TextStyle();
    // A new screen to screen readers, named by the title, so focus moves
    // into it when it opens.
    return Semantics(
      scopesRoute: true,
      namesRoute: true,
      explicitChildNodes: true,
      label: title.trim(),
      child: _panelBody(context, reel, caption, title, base),
    );
  }

  Widget _panelBody(
    BuildContext context,
    Reel reel,
    String caption,
    String title,
    TextStyle base,
  ) {
    return Material(
      color: _panelColor,
      borderRadius: const BorderRadius.vertical(top: Radius.circular(16)),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          GestureDetector(
            behavior: HitTestBehavior.opaque,
            onVerticalDragUpdate: (d) => widget.onDrag(d.delta.dy),
            onVerticalDragEnd: (d) => widget.onDragEnd(d.primaryVelocity ?? 0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const SizedBox(height: 8),
                Center(
                  child: Container(
                    width: 36,
                    height: 4,
                    decoration: BoxDecoration(
                      color: _handleColor,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 12, 8, 4),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Padding(
                          padding: const EdgeInsets.only(top: 8),
                          child: Text(
                            title.trim(),
                            maxLines: 3,
                            overflow: TextOverflow.ellipsis,
                            style: base.copyWith(
                              fontSize: 20,
                              height: 26 / 20,
                              fontWeight: FontWeight.w700,
                              color: Colors.white,
                            ),
                          ),
                        ),
                      ),
                      IconButton(
                        focusNode: widget.closeFocusNode,
                        onPressed: widget.onClose,
                        tooltip: context.l10n.learn_description_close,
                        icon: const Icon(
                          AppAssets.x,
                          size: 24,
                          color: Colors.white,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: NotificationListener<ScrollNotification>(
              onNotification: _onScroll,
              child: ListView(
                // Always takes drags, so a short caption can still be pulled
                // down to close.
                physics: const AlwaysScrollableScrollPhysics(
                  parent: ClampingScrollPhysics(),
                ),
                padding: EdgeInsets.fromLTRB(
                  20,
                  0,
                  20,
                  24 + MediaQuery.paddingOf(context).bottom,
                ),
                children: [
                  Align(
                    alignment: AlignmentDirectional.centerStart,
                    child: ReelSpaceRow(
                      space: reel.space,
                      onOpen: widget.onOpenSpace,
                      onJoin: widget.onJoin,
                    ),
                  ),
                  const SizedBox(height: 16),
                  _Stats(reel: reel),
                  const SizedBox(height: 20),
                  _LinkedText(
                    text: caption,
                    style: base.copyWith(
                      fontSize: 15,
                      height: 22 / 15,
                      color: Colors.white,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// YouTube's stats row: likes, then the day the reel was published.
class _Stats extends StatelessWidget {
  const _Stats({required this.reel});

  final Reel reel;

  @override
  Widget build(BuildContext context) {
    final published = reel.publishedAt?.toLocal();
    final locale = intlFormatLocaleOf(context);
    String digits(String s) => context.isTibetanLocale ? toTibetanDigits(s) : s;
    return Row(
      children: [
        Expanded(
          child: _Stat(
            value: reelCount(context, reel.counts.likes),
            label: context.l10n.learn_description_likes,
          ),
        ),
        // Views go here once the API gives a public view count.
        if (published != null)
          Expanded(
            child: _Stat(
              value: digits(DateFormat.MMMd(locale).format(published)),
              label: digits(DateFormat.y(locale).format(published)),
            ),
          ),
      ],
    );
  }
}

class _Stat extends StatelessWidget {
  const _Stat({required this.value, required this.label});

  final String value;
  final String label;

  @override
  Widget build(BuildContext context) {
    final base = Theme.of(context).textTheme.bodyMedium ?? const TextStyle();
    return MergeSemantics(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            value,
            maxLines: 1,
            style: base.copyWith(
              fontSize: 20,
              height: 26 / 20,
              fontWeight: FontWeight.w700,
              color: Colors.white,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            maxLines: 1,
            style: base.copyWith(
              fontSize: 13,
              height: 18 / 13,
              color: LearnStyle.bodyDim,
            ),
          ),
        ],
      ),
    );
  }
}

/// The caption with its web links tappable.
class _LinkedText extends StatefulWidget {
  const _LinkedText({required this.text, required this.style});

  final String text;
  final TextStyle style;

  @override
  State<_LinkedText> createState() => _LinkedTextState();
}

class _LinkedTextState extends State<_LinkedText> {
  final _recognizers = <TapGestureRecognizer>[];

  void _clear() {
    for (final r in _recognizers) {
      r.dispose();
    }
    _recognizers.clear();
  }

  @override
  void dispose() {
    _clear();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final text = widget.text;
    final links = findChatLinks(text);
    if (links.isEmpty) return Text(text, style: widget.style);
    _clear();
    const linkColor = Color(0xFF3EA6FF);
    final spans = <InlineSpan>[];
    var cursor = 0;
    for (final link in links) {
      if (link.start > cursor) {
        spans.add(TextSpan(text: text.substring(cursor, link.start)));
      }
      final recognizer =
          TapGestureRecognizer()..onTap = () => openLink(link.url);
      _recognizers.add(recognizer);
      spans.add(
        TextSpan(
          text: link.text,
          recognizer: recognizer,
          style: const TextStyle(color: linkColor),
        ),
      );
      cursor = link.end;
    }
    if (cursor < text.length) spans.add(TextSpan(text: text.substring(cursor)));
    return Text.rich(TextSpan(style: widget.style, children: spans));
  }
}
