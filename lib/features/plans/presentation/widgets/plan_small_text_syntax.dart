import 'package:flutter/material.dart';
import 'package:flutter_markdown_plus/flutter_markdown_plus.dart';
import 'package:markdown/markdown.dart' as md;

/// Tag the plan markdown view draws yigchung (small text) runs with.
const String planSmallTag = 'small';

/// Parses Studio's `<small>…</small>` (yigchung, e.g. "recite three times")
/// in plan TEXT subtasks into a `small` element, so it is drawn by
/// [SmallTextBuilder] instead of shown as raw HTML. An unclosed `<small>`
/// doesn't match and stays plain text.
///
/// The inner markdown is kept as one raw text node: the builder replaces the
/// element's single child widget, so parsing it here would draw it twice.
class SmallTextSyntax extends md.InlineSyntax {
  SmallTextSyntax()
    : super(
        r'<small>([\s\S]*?)</small>',
        startCharacter: 0x3C, // '<'
        caseSensitive: false,
      );

  @override
  bool onMatch(md.InlineParser parser, Match match) {
    parser.addNode(md.Element(planSmallTag, [md.Text(match[1]!)]));
    return true;
  }
}

/// Draws a [planSmallTag] element as one inline text run in [style] over its
/// parent's. `flutter_markdown_plus` drops stylesheet entries for custom tags,
/// so the style is applied here. Returning [Text.rich] lets the run merge into
/// the paragraph's selectable text.
///
/// Bold, italic, strikethrough, code and links inside the tag keep their look.
/// Links are styled but not tappable.
class SmallTextBuilder extends MarkdownElementBuilder {
  final TextStyle style;
  final TextStyle? linkStyle;
  final TextStyle? codeStyle;

  SmallTextBuilder({required this.style, this.linkStyle, this.codeStyle});

  @override
  Widget? visitElementAfterWithContext(
    BuildContext context,
    md.Element element,
    TextStyle? preferredStyle,
    TextStyle? parentStyle,
  ) {
    final nodes = md.Document(
      encodeHtml: false,
    ).parseInline(element.textContent);
    final base = (parentStyle ?? const TextStyle()).merge(style);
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
