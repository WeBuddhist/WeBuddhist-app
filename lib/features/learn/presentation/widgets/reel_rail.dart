import 'package:flutter/material.dart';
import 'package:flutter_pecha/core/constants/app_assets.dart';
import 'package:flutter_pecha/core/extensions/context_ext.dart';
import 'package:flutter_pecha/core/l10n/intl_format_locale.dart';
import 'package:flutter_pecha/core/theme/app_colors.dart';
import 'package:flutter_pecha/core/utils/tibetan_numerals.dart';
import 'package:flutter_pecha/features/learn/domain/entities/reel.dart';
import 'package:flutter_pecha/features/learn/presentation/widgets/learn_style.dart';
import 'package:intl/intl.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

/// The right rail (Figma "Right rail"): like, comment, save, share, source
/// and more. 30pt icons with an 18pt label under them, 18pt apart. Source
/// shows only when the reel was cut from something the viewer can open (a
/// text, a plan or the full video).
class ReelRail extends StatelessWidget {
  const ReelRail({
    super.key,
    required this.reel,
    required this.onLike,
    required this.onComments,
    required this.onSave,
    required this.onShare,
    required this.onSource,
    required this.onMore,
  });

  final Reel reel;
  final VoidCallback onLike;
  final VoidCallback onComments;
  final VoidCallback onSave;
  final VoidCallback onShare;
  final VoidCallback onSource;
  final VoidCallback onMore;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final liked = reel.viewer.liked;
    final saved = reel.viewer.saved;
    final source = reel.fullTeaching;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        _RailAction(
          semanticLabel: l10n.learn_like,
          selected: liked,
          icon: liked ? AppAssets.heartFill : AppAssets.heart,
          iconColor: liked ? AppColors.primary : Colors.white,
          label: reelCount(context, reel.counts.likes),
          onTap: onLike,
        ),
        _RailAction(
          semanticLabel: l10n.learn_comments,
          icon: AppAssets.chatCircle,
          label: reelCount(context, reel.counts.comments),
          onTap: onComments,
        ),
        _RailAction(
          semanticLabel: saved ? l10n.learn_saved : l10n.learn_save,
          selected: saved,
          icon:
              saved
                  ? PhosphorIconsFill.bookmarks
                  : PhosphorIconsRegular.bookmarks,
          label: saved ? l10n.learn_saved : l10n.learn_save,
          onTap: onSave,
        ),
        _RailAction(
          semanticLabel: l10n.learn_share,
          icon: AppAssets.share,
          label: l10n.learn_share,
          onTap: onShare,
        ),
        if (source != null)
          _RailAction(
            semanticLabel: l10n.learn_source_named(source.title),
            icon: AppAssets.reelSource,
            label: l10n.learn_source,
            onTap: onSource,
          ),
        _RailAction(
          semanticLabel: l10n.learn_more_options,
          icon: PhosphorIconsFill.dotsThreeOutline,
          onTap: onMore,
          last: true,
        ),
      ],
    );
  }
}

/// Like and comment counts: "1.2K", in the reader's digits.
String reelCount(BuildContext context, int count) {
  final formatted = NumberFormat.compact(
    locale: intlFormatLocaleOf(context),
  ).format(count);
  return context.isTibetanLocale ? toTibetanDigits(formatted) : formatted;
}

class _RailAction extends StatefulWidget {
  const _RailAction({
    required this.semanticLabel,
    required this.icon,
    required this.onTap,
    this.iconColor = Colors.white,
    this.label,
    this.selected,
    this.last = false,
  });

  final String semanticLabel;
  final IconData icon;
  final Color iconColor;
  final String? label;

  /// For toggles (like, save): announced as a toggle's state.
  final bool? selected;
  final VoidCallback onTap;
  final bool last;

  @override
  State<_RailAction> createState() => _RailActionState();
}

class _RailActionState extends State<_RailAction> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final motion = LearnMotion.of(context);
    final label = widget.label;
    return Semantics(
      button: true,
      toggled: widget.selected,
      label: widget.semanticLabel,
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapDown: (_) => setState(() => _pressed = true),
        onTapCancel: () => setState(() => _pressed = false),
        onTapUp: (_) => setState(() => _pressed = false),
        onTap: widget.onTap,
        // 44pt wide target around the 30pt icon; the 18pt gap between
        // actions is split above and below.
        child: Padding(
          padding: EdgeInsets.fromLTRB(7, 0, 7, widget.last ? 0 : 18),
          child: AnimatedScale(
            scale: _pressed ? 0.96 : 1,
            duration: motion(LearnMotion.press),
            curve: LearnMotion.enter,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                SizedBox.square(
                  dimension: 30,
                  child: AnimatedSwitcher(
                    duration: motion(LearnMotion.appear),
                    switchInCurve: LearnMotion.enter,
                    switchOutCurve: LearnMotion.exit,
                    transitionBuilder:
                        (child, animation) => ScaleTransition(
                          scale: Tween(begin: 0.3, end: 1.0).animate(animation),
                          child: FadeTransition(
                            opacity: animation,
                            child: child,
                          ),
                        ),
                    child: Icon(
                      widget.icon,
                      key: ValueKey(widget.icon),
                      size: 30,
                      color: widget.iconColor,
                      shadows: LearnStyle.shadow,
                    ),
                  ),
                ),
                if (label != null) ...[
                  const SizedBox(height: 4),
                  Text(label, style: LearnStyle.railLabel(context)),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
