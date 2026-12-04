import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_markdown_plus/flutter_markdown_plus.dart';
import 'package:flutter_pecha/core/extensions/context_ext.dart';
import 'package:flutter_pecha/features/group_profile/presentation/widgets/group_profile_drawer.dart';
import 'package:flutter_pecha/features/plans/presentation/widgets/plan_small_text_syntax.dart';
import 'package:flutter_pecha/features/texts/presentation/widgets/segment_drawer.dart';
import 'package:flutter_pecha/shared/utils/helper_functions.dart';
import 'package:flutter_pecha/core/utils/url_opener.dart';

// Yigchung (`<small>`) per the Figma text reader design (node 23474:5576):
// the body text colour at 80% opacity, Tibetan 16 on 20 upright, Latin
// 14 on 16 italic.
const double _planYigchungOpacity = 0.8;
const double _planYigchungScaleTibetan = 0.8;
const double _planYigchungScale = 0.875;

final RegExp _tibetanScript = RegExp(r'\p{Script=Tibetan}', unicode: true);
final RegExp _letter = RegExp(r'\p{L}', unicode: true);
final RegExp _latinLetter = RegExp(r'\p{Script=Latin}', unicode: true);

/// Renders markdown content for plan TEXT subtasks.
///
/// - Selectable text (matches the previous `SelectableText` behaviour).
/// - Locale-aware system (sans-serif) font and line height for Tibetan / EN / ZH.
/// - Headings, lists, emphasis and blockquotes scale off [fontSize] so the
///   reader font-size bottom sheet still drives the whole document.
/// - `[label](url)` opens in the in-app browser.
/// - Studio's `<small>…</small>` renders as yigchung (small text), inline
///   and selectable, styled per the Figma text reader design.
/// - Images are intentionally disabled — plan markdown is not expected to
///   include them and disabling avoids accidental network fetches.
class PlanInlineMarkdownView extends StatefulWidget {
  final String content;
  final double fontSize;

  const PlanInlineMarkdownView({
    super.key,
    required this.content,
    required this.fontSize,
  });

  @override
  State<PlanInlineMarkdownView> createState() => _PlanInlineMarkdownViewState();
}

class _PlanInlineMarkdownViewState extends State<PlanInlineMarkdownView> {
  /// One tap recognizer per link in or around small text. Kept until dispose:
  /// [MarkdownBody] goes on showing spans it built earlier when neither its
  /// data nor its style changes, so a rebuild can't safely dispose them.
  final Map<String, TapGestureRecognizer> _smallLinkRecognizers = {};

  double get fontSize => widget.fontSize;

  @override
  void dispose() {
    for (final recognizer in _smallLinkRecognizers.values) {
      recognizer.dispose();
    }
    super.dispose();
  }

  TapGestureRecognizer _smallLinkRecognizer(String href) =>
      _smallLinkRecognizers.putIfAbsent(
        href,
        () =>
            TapGestureRecognizer()
              ..onTap = () => _openExternalLink(context, href),
      );

  @override
  Widget build(BuildContext context) {
    final language = Localizations.localeOf(context).toLanguageTag();
    final theme = Theme.of(context);
    return MarkdownBody(
      data: widget.content,
      selectable: true,
      shrinkWrap: true,
      softLineBreak: true,
      inlineSyntaxes: [SmallTextSyntax(), SmallTextLinkSyntax()],
      builders: {
        planSmallTag: SmallTextBuilder(
          styleFor: (text) => _yigchungStyle(theme, text),
          linkStyle: _linkStyle(theme),
          linkRecognizer: _smallLinkRecognizer,
          codeStyle: TextStyle(
            fontFamily: 'monospace',
            backgroundColor: theme.colorScheme.surfaceContainerHighest,
          ),
        ),
      },
      imageBuilder: (_, __, ___) => const SizedBox.shrink(),
      onTapLink: (_, href, __) => _openExternalLink(context, href),
      styleSheet: _buildStyleSheet(context, language),
    );
  }

  MarkdownStyleSheet _buildStyleSheet(BuildContext context, String language) {
    final theme = Theme.of(context);
    final onSurface = theme.colorScheme.onSurface;
    final fontFamily = getSystemFontFamily(language, text: widget.content);
    final lineHeight = getLineHeight(language) ?? 1.6;

    TextStyle text(double size, {FontWeight? weight}) {
      return TextStyle(
        fontSize: size,
        height: lineHeight,
        fontFamily: fontFamily,
        fontWeight: weight,
        color: onSurface,
      );
    }

    return MarkdownStyleSheet.fromTheme(theme).copyWith(
      p: text(fontSize),
      // Inline styles merge over their parent's, so they set only what they
      // change: bold inside a heading or `<small>` keeps that size and colour.
      strong: const TextStyle(fontWeight: FontWeight.bold),
      em: const TextStyle(fontStyle: FontStyle.italic),
      h1: text(fontSize * 1.6, weight: FontWeight.bold),
      h2: text(fontSize * 1.4, weight: FontWeight.bold),
      h3: text(fontSize * 1.2, weight: FontWeight.bold),
      h4: text(fontSize * 1.1, weight: FontWeight.w600),
      h5: text(fontSize, weight: FontWeight.w600),
      h6: text(fontSize, weight: FontWeight.w600),
      listBullet: text(fontSize),
      blockquote: text(fontSize).copyWith(
        fontStyle: FontStyle.italic,
        color: onSurface.withValues(alpha: 0.75),
      ),
      blockquoteDecoration: BoxDecoration(
        color: theme.colorScheme.surfaceContainerHighest.withValues(alpha: 0.4),
        border: Border(
          left: BorderSide(
            color: theme.colorScheme.primary.withValues(alpha: 0.5),
            width: 3,
          ),
        ),
      ),
      code: TextStyle(
        fontSize: fontSize * 0.95,
        fontFamily: 'monospace',
        color: onSurface,
        backgroundColor: theme.colorScheme.surfaceContainerHighest,
      ),
      a: _linkStyle(theme),
      tableHead: text(fontSize, weight: FontWeight.w600),
      tableBody: text(fontSize),
      blockSpacing: fontSize * 0.75,
    );
  }

  TextStyle _linkStyle(ThemeData theme) => TextStyle(
    color: theme.colorScheme.primary,
    decoration: TextDecoration.underline,
  );

  /// Styled by the script of the yigchung itself, not the UI language: a
  /// content language without a UI translation (e.g. `tib`, `ja`) keeps the
  /// UI in English. Tibetan gets its own size; italic only when every letter
  /// is Latin, since Tibetan, Devanagari and Chinese have no italic face.
  TextStyle _yigchungStyle(ThemeData theme, String text) {
    final tibetan = _tibetanScript.hasMatch(text);
    final letters = _letter.allMatches(text).map((m) => m[0]!).toList();
    final latin =
        !tibetan &&
        letters.isNotEmpty &&
        letters.every((letter) => _latinLetter.hasMatch(letter));
    return TextStyle(
      fontSize:
          fontSize * (tibetan ? _planYigchungScaleTibetan : _planYigchungScale),
      fontStyle: latin ? FontStyle.italic : FontStyle.normal,
      color: theme.colorScheme.onSurface.withValues(
        alpha: _planYigchungOpacity,
      ),
    );
  }

  Future<void> _openExternalLink(BuildContext context, String? href) async {
    if (href == null || href.isEmpty) return;
    try {
      final uri = Uri.parse(href);

      if (uri.scheme == 'drawer') {
        final id = uri.pathSegments.isNotEmpty ? uri.pathSegments.first : null;
        if (id != null && id.isNotEmpty && context.mounted) {
          switch (uri.host) {
            case 'group':
              GroupProfileDrawer.show(context, id);
            case 'segment':
              SegmentDrawer.show(context, id);
          }
        }
        return;
      }

      if (await openUrl(uri.toString())) return;
      if (context.mounted) context.showSnackBar(context.l10n.link_cannot_open);
    } catch (_) {
      if (context.mounted) context.showSnackBar(context.l10n.link_invalid);
    }
  }
}
