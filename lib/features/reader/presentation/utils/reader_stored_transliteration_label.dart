import 'package:flutter/widgets.dart';
import 'package:flutter_pecha/core/utils/get_language.dart';
import 'package:flutter_pecha/features/reader/domain/transliteration/stored_transliteration.dart';

/// The name the reader gives a stored transliteration: the language it is
/// written for, in that language (English, Français, 中文), since that is who
/// reads it. Where two of [options] are for the same readers, each also names
/// what sets it apart: its script when they differ in script (`中文 · 繁體`,
/// `中文 · Roman`), and where it comes from when they share the script too
/// (`English · kagyumonlam.org`).
String storedTransliterationLabel(
  BuildContext context,
  StoredTransliteration option,
  List<StoredTransliteration> options,
) {
  final source = option.source;
  return [
    _audienceName(context, option),
    if (option.audience.isNotEmpty &&
        storedTransliterationNeedsScript(option, options))
      _scriptName(option.script, ofLanguage: false),
    if (source != null && storedTransliterationNeedsSource(option, options))
      storedTransliterationSourceLabel(source),
  ].join(' · ');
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

/// A script's name. On its own ([ofLanguage]) it stands in for a
/// transliteration that does not say who it is for, so Chinese characters and
/// Tibetan go by their language; beside a language name it is the script only.
String _scriptName(String script, {bool ofLanguage = true}) => switch (script
    .toLowerCase()) {
  'latn' => 'Roman',
  'hant' => ofLanguage ? getNativeLanguageName('zh') ?? script : '繁體',
  'hans' => ofLanguage ? getNativeLanguageName('zh') ?? script : '简体',
  'hani' => ofLanguage ? getNativeLanguageName('zh') ?? script : '漢字',
  'cyrl' => 'Кириллица',
  'deva' => 'देवनागरी',
  'tibt' => getNativeLanguageName('bo') ?? script,
  _ => script,
};
