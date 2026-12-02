import 'package:flutter_pecha/features/practice/domain/entities/chant_book.dart';
import 'package:flutter_test/flutter_test.dart';

ChantBook _book(String id, {bool isDraft = false}) => ChantBook(
  id: id,
  name: id,
  source: ChantBookSource.space,
  isDraft: isDraft,
);

void main() {
  test('drafts go first in your spaces, each book once', () {
    const books = SpaceChantBooks(
      yours: [ChantBook(id: 'a', name: 'a', source: ChantBookSource.space)],
      others: [ChantBook(id: 'd1', name: 'd1', source: ChantBookSource.space)],
      isPartial: true,
    );

    final merged = books.withDraftsFirst([
      _book('d1', isDraft: true),
      _book('d2', isDraft: true),
    ]);

    expect(merged.yours.map((b) => b.id), ['d1', 'd2', 'a']);
    expect(merged.others, isEmpty);
    expect(merged.isPartial, isTrue);
    expect(merged.hasYourSpaces, isTrue);
  });

  test('no drafts leaves the books as they were', () {
    const books = SpaceChantBooks(
      yours: [ChantBook(id: 'a', name: 'a', source: ChantBookSource.space)],
    );

    expect(identical(books.withDraftsFirst(const []), books), isTrue);
  });
}
