import 'package:flutter/widgets.dart';
import 'package:flutter_pecha/core/utils/get_language.dart';
import 'package:flutter_pecha/features/reader/domain/transliteration/stored_transliteration.dart';

/// The name the reader gives a stored transliteration: the language it is
/// written for, in that language (English, Français, 中文), since that is who
/// reads it. Where two of [options] are for the same readers in the same
/// script, each also names where it comes from (`English · kagyumonlam.org`).
String storedTransliterationLabel(
  BuildContext context,
  StoredTransliteration option,
  List<StoredTransliteration> options,
) {
  final name = _audienceName(context, option);
  final source = option.source;
  if (source == null || !storedTransliterationNeedsSource(option, options)) {
    return name;
  }
  return '$name · ${storedTransliterationSourceLabel(source)}';
}

String _audienceName(BuildContext context, StoredTransliteration option) {
  final audience = option.audience;
  if (audience.isEmpty) return _scriptName(option.script);
  final native = getNativeLanguageName(audience);
  if (native != null) return native;
  final name = getLanguageName(audience, context);
  if (name != audience) return name;
  // Not a language the app knows: the library's own word for the readers.
  return audience[0].toUpperCase() + audience.substring(1);
}

/// A script's name, for a transliteration that does not say who it is for.
String _scriptName(String script) => switch (script.toLowerCase()) {
  'latn' => 'Roman',
  'hant' || 'hans' || 'hani' => getNativeLanguageName('zh') ?? script,
  'cyrl' => 'Кириллица',
  'deva' => 'देवनागरी',
  'tibt' => getNativeLanguageName('bo') ?? script,
  _ => script,
};
