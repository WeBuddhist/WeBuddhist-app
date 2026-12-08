import 'package:flutter/material.dart';
import 'package:flutter_pecha/core/extensions/context_ext.dart';
import 'package:flutter_pecha/features/practice/domain/entities/chant_book.dart';
import 'package:flutter_pecha/features/practice/presentation/screens/chant_books_see_all_screen.dart';
import 'package:flutter_pecha/features/practice/presentation/providers/practice_spaces_providers.dart';
import 'package:flutter_pecha/features/practice/presentation/widgets/chants/chant_load_notice.dart';
import 'package:flutter_pecha/features/practice/presentation/widgets/chants/chant_section_header.dart';
import 'package:flutter_pecha/features/practice/presentation/widgets/practice_spaces_section.dart';

/// A space's chant books at the top of its Practices tab (Figma "space
/// chantbook view"): a "Chant books" heading with See all, over a rail of
/// the cards the Chants page uses, so a chant book looks the same in both
/// places and stands apart from the space's other practices below.
///
/// When the books could not be read, [onRetry] sits under the heading.
class SpaceChantBooksSection extends StatelessWidget {
  const SpaceChantBooksSection({
    super.key,
    required this.spaceId,
    required this.books,
    this.onRetry,
  });

  final String spaceId;
  final List<ChantBook> books;

  /// Set when the books failed to load.
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final onRetry = this.onRetry;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        ChantSectionHeader(
          title: l10n.chants_chant_books,
          onSeeAll:
              books.isEmpty
                  ? null
                  : () => openChantBooksSeeAll(
                    context,
                    ChantBooksSeeAll.space,
                    spaceId: spaceId,
                  ),
        ),
        if (books.isEmpty && onRetry != null)
          ChantLoadNotice(message: l10n.unableToLoad, onRetry: onRetry)
        else
          PracticeChantBookRail(
            books: books.take(practiceSpacePreviewLimit).toList(),
          ),
      ],
    );
  }
}
