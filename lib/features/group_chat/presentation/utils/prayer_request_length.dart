import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

/// The longest prayer request the backend takes
/// (PRAYER_REQUEST_BODY_MAX_LENGTH), else it refuses with
/// PRAYER_BODY_TOO_LONG.
const int prayerRequestMaxLength = 280;

/// Length as the backend counts it: Unicode code points, not the characters
/// on screen. A Tibetan stack such as སྐྱ is one character but three code
/// points.
int prayerRequestLength(String text) => text.runes.length;

/// Whether the backend takes [body] as a prayer request's text. It counts
/// the trimmed text.
bool prayerRequestFits(String body) =>
    prayerRequestLength(body.trim()) <= prayerRequestMaxLength;

/// Stops a prayer request growing past [prayerRequestMaxLength]. Typed or
/// pasted text is cut to what still fits, at a whole character. Text
/// already over the limit, such as an older request being edited, may
/// still shrink. Input an IME is still composing is let through, as
/// Flutter's own length limit does.
class PrayerRequestLengthFormatter extends TextInputFormatter {
  const PrayerRequestLengthFormatter();

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    if (newValue.composing.isValid) return newValue;
    final length = prayerRequestLength(newValue.text);
    if (length <= prayerRequestMaxLength ||
        length <= prayerRequestLength(oldValue.text)) {
      return newValue;
    }
    final before = oldValue.text.characters.toList();
    final after = newValue.text.characters.toList();
    // What the edit put in: everything between the unchanged start and end.
    var start = 0;
    while (start < before.length &&
        start < after.length &&
        before[start] == after[start]) {
      start++;
    }
    var end = 0;
    while (end < before.length - start &&
        end < after.length - start &&
        before[before.length - 1 - end] == after[after.length - 1 - end]) {
      end++;
    }
    final head = after.sublist(0, start).join();
    final tail = after.sublist(after.length - end).join();
    var room =
        prayerRequestMaxLength -
        prayerRequestLength(head) -
        prayerRequestLength(tail);
    final kept = StringBuffer();
    for (final character in after.sublist(start, after.length - end)) {
      final size = prayerRequestLength(character);
      if (size > room) break;
      kept.write(character);
      room -= size;
    }
    final caret = head.length + kept.length;
    return TextEditingValue(
      text: '$head$kept$tail',
      selection: TextSelection.collapsed(offset: caret),
    );
  }
}
