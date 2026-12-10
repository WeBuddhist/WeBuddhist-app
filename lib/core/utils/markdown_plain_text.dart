import 'package:markdown/markdown.dart' as md;

/// Tags that end a run of text: their text is kept apart from the next.
const _breakingTags = {
  'p',
  'h1',
  'h2',
  'h3',
  'h4',
  'h5',
  'h6',
  'li',
  'blockquote',
  'pre',
  'br',
  'hr',
  'tr',
  'th',
  'td',
};

final _htmlTag = RegExp(r'<[^>]*>');
final _whitespace = RegExp(r'\s+');

/// [markdown] as one line of readable text, for a preview: formatting marks,
/// link addresses, images and inline HTML tags (such as Studio's `<small>`)
/// go, the words they wrap stay. Parsed as GitHub-flavored Markdown, as the
/// event page draws it.
String markdownToPlainText(String markdown) {
  if (markdown.trim().isEmpty) return '';
  final nodes = md.Document(
    extensionSet: md.ExtensionSet.gitHubFlavored,
    encodeHtml: false,
  ).parse(markdown);
  final buffer = StringBuffer();
  void write(md.Node node) {
    if (node is md.Text) {
      buffer.write(node.text.replaceAll(_htmlTag, ''));
    } else if (node is md.Element) {
      if (node.tag == 'img') return;
      final breaks = _breakingTags.contains(node.tag);
      if (breaks) buffer.write(' ');
      node.children?.forEach(write);
      if (breaks) buffer.write(' ');
    }
  }

  nodes.forEach(write);
  return buffer.toString().replaceAll(_whitespace, ' ').trim();
}
