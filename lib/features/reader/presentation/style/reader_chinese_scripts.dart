import 'package:flutter_pecha/core/theme/font_config.dart';
import 'package:flutter_pecha/core/theme/simplified_chinese.dart';
import 'package:flutter_pecha/features/reader/presentation/style/reader_script.dart';

/// Whether a shown text's original and its translation are Simplified
/// Chinese, each decided for the text as a whole.
///
/// Content APIs label both scripts `zh`, and many lines use only characters
/// the two share, so one line alone often cannot tell. Deciding per text
/// keeps every line, heading and verse number of a Simplified text in the
/// same font.
class ReaderChineseScripts {
  const ReaderChineseScripts({
    this.original = false,
    this.translation = false,
    this.originalIsChinese = true,
  });

  /// Nothing known: each line decides from its own text.
  static const none = ReaderChineseScripts();

  final bool original;
  final bool translation;

  /// Whether the original is in Chinese. When it is not, a Chinese line
  /// drawn in an original's role, such as a translation's own heading,
  /// belongs to the translation.
  final bool originalIsChinese;

  /// Whether a Chinese line belongs to a Simplified text: a translation's
  /// line when [translationLine], else the original's.
  bool simplified({required bool translationLine}) =>
      translationLine || !originalIsChinese ? translation : original;

  @override
  bool operator ==(Object other) =>
      other is ReaderChineseScripts &&
      other.original == original &&
      other.translation == translation &&
      other.originalIsChinese == originalIsChinese;

  @override
  int get hashCode => Object.hash(original, translation, originalIsChinese);
}

/// Whether a text in [language] whose loaded lines are [lines] is
/// Simplified Chinese: its code says so, or any line holds a character
/// only Simplified uses. A Traditional text has none of those characters.
bool readerTextIsSimplified(String? language, Iterable<String?> lines) =>
    ReaderScript.ofLanguage(language) == ReaderScript.chinese &&
    (AppFontConfig.isSimplifiedChinese(language) ||
        lines.any(hasSimplifiedChinese));
