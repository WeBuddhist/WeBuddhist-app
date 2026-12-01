import 'package:flutter_pecha/features/reader/constants/reader_constants.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('ReaderConstants.headerVisible', () {
    test('the reader pins its header', () {
      expect(ReaderConstants.pinReaderHeader, isTrue);
    });

    test('a pinned header stays while focus mode puts the bars away', () {
      expect(ReaderConstants.headerVisible(barsVisible: false), isTrue);
      expect(ReaderConstants.headerVisible(barsVisible: true), isTrue);
    });

    test('an unpinned header follows the bars', () {
      expect(
        ReaderConstants.headerVisible(barsVisible: false, pinned: false),
        isFalse,
      );
      expect(
        ReaderConstants.headerVisible(barsVisible: true, pinned: false),
        isTrue,
      );
    });
  });
}
