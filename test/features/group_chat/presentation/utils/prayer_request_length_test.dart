import 'package:flutter/services.dart';
import 'package:flutter_pecha/features/group_chat/presentation/utils/prayer_request_length.dart';
import 'package:flutter_test/flutter_test.dart';

TextEditingValue _value(String text, [int? caret]) => TextEditingValue(
  text: text,
  selection: TextSelection.collapsed(offset: caret ?? text.length),
);

TextEditingValue _edit(TextEditingValue old, TextEditingValue next) =>
    const PrayerRequestLengthFormatter().formatEditUpdate(old, next);

void main() {
  group('prayerRequestLength', () {
    test('counts code points, as the backend does', () {
      expect(prayerRequestLength('abc'), 3);
      // One stack on screen, three code points.
      expect(prayerRequestLength('སྐྱ'), 3);
    });

    test('fits counts the trimmed text', () {
      expect(prayerRequestFits('a' * 280), isTrue);
      expect(prayerRequestFits('${'a' * 280}\n  '), isTrue);
      expect(prayerRequestFits('a' * 281), isFalse);
    });
  });

  group('PrayerRequestLengthFormatter', () {
    test('lets text up to the limit through', () {
      final next = _value('a' * 280);
      expect(_edit(_value('a' * 279), next), next);
    });

    test('cuts a paste at the end to what fits', () {
      final result = _edit(_value('a' * 270), _value('a' * 270 + 'b' * 20));
      expect(result.text, 'a' * 270 + 'b' * 10);
      expect(result.selection.baseOffset, 280);
    });

    test('cuts a paste in the middle without losing the text after it', () {
      final old = _value('${'a' * 140}${'z' * 130}', 140);
      final result = _edit(
        old,
        _value('${'a' * 140}${'b' * 20}${'z' * 130}', 160),
      );
      expect(result.text, '${'a' * 140}${'b' * 10}${'z' * 130}');
      expect(result.selection.baseOffset, 150);
    });

    test('never splits a Tibetan stack', () {
      // 278 + a three-code-point stack would be 281.
      final result = _edit(_value('a' * 278), _value('${'a' * 278}སྐྱ'));
      expect(result.text, 'a' * 278);
    });

    test('text already over the limit can shrink but not grow', () {
      final over = _value('a' * 300);
      final shorter = _value('a' * 299);
      expect(_edit(over, shorter), shorter);
      expect(_edit(over, _value('a' * 301)).text, 'a' * 300);
    });

    test('lets text an IME is still composing through', () {
      final composing = TextEditingValue(
        text: 'a' * 290,
        selection: const TextSelection.collapsed(offset: 290),
        composing: const TextRange(start: 279, end: 290),
      );
      expect(_edit(_value('a' * 279), composing), composing);
    });
  });
}
