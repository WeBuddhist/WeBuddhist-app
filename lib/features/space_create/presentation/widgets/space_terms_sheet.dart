import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_markdown_plus/flutter_markdown_plus.dart';
import 'package:flutter_pecha/core/extensions/context_ext.dart';
import 'package:flutter_pecha/features/space_create/presentation/widgets/space_form_widgets.dart';

/// The practice-space terms, the same text Studio shows its creators
/// (WeBuddhist-Studio `src/content/terms/practice-space.*.md`). Studio has
/// English, Tibetan and Chinese; other languages read the English.
Future<void> showSpaceTermsSheet(BuildContext context) {
  final languageCode = Localizations.localeOf(context).languageCode;
  final file = switch (languageCode) {
    'bo' => 'bo',
    'zh' => 'zh',
    _ => 'en',
  };
  return showSpaceSheet<void>(
    context,
    builder:
        (_) => _TermsSheet(assetPath: 'assets/terms/practice-space.$file.md'),
  );
}

class _TermsSheet extends StatelessWidget {
  const _TermsSheet({required this.assetPath});

  final String assetPath;

  /// The document's own heading titles the sheet, as in Studio.
  static (String?, String) _splitHeading(String markdown) {
    final lines = markdown.trimLeft().split('\n');
    if (lines.isNotEmpty && lines.first.startsWith('# ')) {
      return (
        lines.first.substring(2).trim(),
        lines.skip(1).join('\n').trimLeft(),
      );
    }
    return (null, markdown);
  }

  @override
  Widget build(BuildContext context) {
    final colors = SpaceFormColors.of(context);
    final maxHeight = MediaQuery.sizeOf(context).height * 0.85;
    final bottomInset = MediaQuery.viewPaddingOf(context).bottom;

    return ConstrainedBox(
      constraints: BoxConstraints(maxHeight: maxHeight),
      child: FutureBuilder<String>(
        future: rootBundle.loadString(assetPath),
        builder: (context, snapshot) {
          final (heading, body) = _splitHeading(snapshot.data ?? '');
          return Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SpaceSheetHeader(
                title: heading ?? context.l10n.space_create_terms_link,
              ),
              Flexible(
                child:
                    snapshot.hasData
                        ? SingleChildScrollView(
                          padding: EdgeInsets.fromLTRB(
                            20,
                            16,
                            20,
                            24 + bottomInset,
                          ),
                          child: MarkdownBody(
                            data: body,
                            styleSheet: MarkdownStyleSheet(
                              p: TextStyle(
                                fontSize: 14,
                                height: 1.45,
                                color: colors.textPrimary,
                              ),
                              h2: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w600,
                                color: colors.textPrimary,
                              ),
                              h2Padding: const EdgeInsets.only(top: 12),
                            ),
                          ),
                        )
                        : const Padding(
                          padding: EdgeInsets.all(32),
                          child: Center(child: CircularProgressIndicator()),
                        ),
              ),
            ],
          );
        },
      ),
    );
  }
}
