import 'package:flutter/material.dart';
import 'package:flutter_pecha/core/constants/app_assets.dart';
import 'package:flutter_pecha/core/extensions/context_ext.dart';
import 'package:flutter_pecha/core/widgets/avatar_fallback.dart';
import 'package:flutter_pecha/core/widgets/cached_network_image_widget.dart';
import 'package:flutter_pecha/features/learn/domain/entities/reel.dart';
import 'package:flutter_pecha/features/learn/presentation/widgets/learn_style.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

/// Figma "Post info": the space row, the caption and the optional Full
/// teaching chip, 10pt apart.
class ReelPostInfo extends StatelessWidget {
  const ReelPostInfo({
    super.key,
    required this.reel,
    required this.onOpenSpace,
    required this.onJoin,
    required this.onFullTeaching,
  });

  final Reel reel;
  final VoidCallback onOpenSpace;
  final VoidCallback onJoin;
  final VoidCallback onFullTeaching;

  @override
  Widget build(BuildContext context) {
    // Plan and text teachings need their own screens loaded first; until
    // those are wired, only web links show the chip.
    final fullTeaching =
        reel.fullTeaching?.type == ReelFullTeachingType.url
            ? reel.fullTeaching
            : null;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        _SpaceRow(space: reel.space, onOpen: onOpenSpace, onJoin: onJoin),
        if (reel.caption.trim().isNotEmpty) ...[
          const SizedBox(height: 10),
          ReelCaption(text: reel.caption),
        ],
        if (fullTeaching != null) ...[
          const SizedBox(height: 10),
          _FullTeachingChip(title: fullTeaching.title, onTap: onFullTeaching),
        ],
      ],
    );
  }
}

/// Avatar, name and, until the viewer has joined, the Join pill.
class _SpaceRow extends StatelessWidget {
  const _SpaceRow({
    required this.space,
    required this.onOpen,
    required this.onJoin,
  });

  final ReelSpace space;
  final VoidCallback onOpen;
  final VoidCallback onJoin;

  @override
  Widget build(BuildContext context) {
    final avatarUrl = space.avatarUrl;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Flexible(
          child: Semantics(
            button: true,
            label: context.l10n.learn_open_space(space.name),
            excludeSemantics: true,
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: onOpen,
              child: ConstrainedBox(
                constraints: const BoxConstraints(minHeight: 44),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    ClipOval(
                      child: SizedBox.square(
                        dimension: 32,
                        child:
                            avatarUrl == null
                                ? const AvatarFallback(isDark: true, size: 32)
                                : CachedNetworkImageWidget(
                                  imageUrl: avatarUrl,
                                  width: 32,
                                  height: 32,
                                  errorWidget: const AvatarFallback(
                                    isDark: true,
                                    size: 32,
                                  ),
                                ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Flexible(
                      child: Text(
                        space.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: LearnStyle.spaceName(context),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
        if (!space.isFollowing) ...[
          const SizedBox(width: 8),
          _JoinPill(onTap: onJoin),
        ],
      ],
    );
  }
}

class _JoinPill extends StatelessWidget {
  const _JoinPill({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        // 44pt tall target around the 26pt pill.
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 9),
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: LearnStyle.joinFill,
              border: Border.all(color: LearnStyle.joinBorder),
              borderRadius: BorderRadius.circular(999),
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
              child: Text(
                context.l10n.learn_join,
                style: LearnStyle.smallButton(context),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Two lines, then "… more". Tapping opens the whole caption; tapping again
/// closes it.
class ReelCaption extends StatefulWidget {
  const ReelCaption({super.key, required this.text});

  final String text;

  @override
  State<ReelCaption> createState() => _ReelCaptionState();
}

class _ReelCaptionState extends State<ReelCaption> {
  static const _collapsedLines = 2;
  bool _expanded = false;

  @override
  Widget build(BuildContext context) {
    final style = LearnStyle.caption(context);
    final more = context.l10n.learn_caption_more;
    final motion = LearnMotion.of(context);
    return LayoutBuilder(
      builder: (context, constraints) {
        final painter = TextPainter(
          text: TextSpan(text: widget.text, style: style),
          maxLines: _collapsedLines,
          textDirection: Directionality.of(context),
          textScaler: MediaQuery.textScalerOf(context),
        )..layout(maxWidth: constraints.maxWidth);
        final clipped = painter.didExceedMaxLines;
        painter.dispose();

        final Widget text;
        if (!clipped || _expanded) {
          text = Text(widget.text, style: style);
        } else {
          // Two lines of caption, then "… more" on the third, as drawn.
          text = Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                widget.text,
                style: style,
                maxLines: _collapsedLines,
                overflow: TextOverflow.clip,
              ),
              Text('… $more', style: style),
            ],
          );
        }

        final body = AnimatedSize(
          duration: motion(LearnMotion.resize),
          curve: LearnMotion.inOut,
          alignment: Alignment.bottomLeft,
          child: ConstrainedBox(
            constraints: BoxConstraints(
              // Long captions scroll inside the open box rather than push the
              // row off screen.
              maxHeight: _expanded ? 220 : double.infinity,
            ),
            child: SingleChildScrollView(
              physics:
                  _expanded
                      ? const ClampingScrollPhysics()
                      : const NeverScrollableScrollPhysics(),
              child: text,
            ),
          ),
        );

        if (!clipped) return body;
        return GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: () => setState(() => _expanded = !_expanded),
          child: body,
        );
      },
    );
  }
}

/// White pill: book icon, "Full teaching · <title>", caret.
class _FullTeachingChip extends StatelessWidget {
  const _FullTeachingChip({required this.title, required this.onTap});

  final String title;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final style = LearnStyle.smallButton(context, color: Colors.black);
    return Semantics(
      button: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Padding(
          // 44pt tall target around the 30pt chip.
          padding: const EdgeInsets.symmetric(vertical: 7),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 280),
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: LearnStyle.chipFill,
                borderRadius: BorderRadius.circular(999),
              ),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(10, 7, 8, 7),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      AppAssets.bookOpen,
                      size: 16,
                      color: Colors.black,
                    ),
                    const SizedBox(width: 6),
                    Flexible(
                      child: Text(
                        '${context.l10n.learn_full_teaching} · $title',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: style,
                      ),
                    ),
                    const SizedBox(width: 6),
                    const Icon(
                      PhosphorIconsRegular.caretRight,
                      size: 14,
                      color: Colors.black,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
