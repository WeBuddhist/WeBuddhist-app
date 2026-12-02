import 'package:flutter/material.dart';
import 'package:flutter_markdown_plus/flutter_markdown_plus.dart';
import 'package:markdown/markdown.dart' as md;

/// Tag the plan markdown view draws yigchung (small text) runs with.
const String planSmallTag = 'small';

/// A [planSmallTag] element. Its one child is the raw inner text: the builder
/// replaces the element's single child widget, so parsed children would be
/// drawn twice. The parsed inner markdown rides along in [inner].
class _SmallElement extends md.Element {
  final List<md.Node> inner;

  _SmallElement(String raw, this.inner) : super(planSmallTag, [md.Text(raw)]);
}

/// Parses Studio's `<small>…</small>` (yigchung, e.g. "recite three times")
/// in plan TEXT subtasks into a `small` element, so it is drawn by
/// [SmallTextBuilder] instead of shown as raw HTML. An unclosed `<small>`
/// doesn't match and stays plain text.
class SmallTextSyntax extends md.InlineSyntax {
  SmallTextSyntax()
    : super(
        r'<small>([\s\S]*?)</small>',
        startCharacter: 0x3C, // '<'
        caseSensitive: false,
      );

  @override
  bool onMatch(md.InlineParser parser, Match match) {
    final raw = match[1]!;
    // Parsed against the outer document, so links inside the tag can use its
    // reference definitions (`[guide][ref]` with `[ref]: …` elsewhere).
    final inner = md.InlineParser(raw, parser.document).parse();
    parser.addNode(_SmallElement(raw, inner));
    return true;
  }
}

/// Draws a [planSmallTag] element as one inline text run, styled by
/// [styleFor] its text over its parent's style. `flutter_markdown_plus` drops
/// stylesheet entries for custom tags, so the style is applied here.
/// Returning [Text.rich] lets the run merge into the paragraph's selectable
/// text.
///
/// Bold, italic, strikethrough, code and links inside the tag keep their look.
/// Links are styled but not tappable.
class SmallTextBuilder extends MarkdownElementBuilder {
  final TextStyle Function(String text) styleFor;
  final TextStyle? linkStyle;
  final TextStyle? codeStyle;

  SmallTextBuilder({required this.styleFor, this.linkStyle, this.codeStyle});

  @override
  Widget? visitElementAfterWithContext(
    BuildContext context,
    md.Element element,
    TextStyle? preferredStyle,
    TextStyle? parentStyle,
  ) {
    final nodes =
        element is _SmallElement
            ? element.inner
            : md.Document(encodeHtml: false).parseInline(element.textContent);
    // The displayed text: link destinations and reference names in the raw
    // markdown are never shown, so they must not pick the style.
    final visible = nodes.map((node) => node.textContent).join();
    final base = (parentStyle ?? const TextStyle()).merge(styleFor(visible));
    return Text.rich(TextSpan(children: _leaves(nodes, base)));
  }

  /// Flat text runs, each with its full style: when merging inline widgets,
  /// `flutter_markdown_plus` keeps only the root span's direct children and
  /// drops the root's style.
  List<TextSpan> _leaves(List<md.Node> nodes, TextStyle style) => [
    for (final node in nodes)
      if (node is md.Text)
        TextSpan(text: node.text, style: style)
      else if (node is md.Element && node.tag == 'br')
        TextSpan(text: '\n', style: style)
      else if (node is md.Element)
        ..._leaves(node.children ?? const [], style.merge(_tagStyle(node.tag))),
  ];

  TextStyle? _tagStyle(String tag) => switch (tag) {
    'strong' => const TextStyle(fontWeight: FontWeight.bold),
    'em' => const TextStyle(fontStyle: FontStyle.italic),
    'del' => const TextStyle(decoration: TextDecoration.lineThrough),
    'code' => codeStyle,
    'a' => linkStyle,
    _ => null,
  };
}
