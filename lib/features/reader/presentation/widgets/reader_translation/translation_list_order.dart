import 'package:flutter_pecha/features/reader/data/models/reader_slot_config.dart';
import 'package:flutter_pecha/features/texts/data/models/translation/segment_translation.dart';

/// How the versions sheet lists its cards.
///
/// [pinned] is the first version whose text id matches the plan task's
/// `translation_text_id`. It is drawn above every language section and left
/// out of [groups]. Later cards with the same id stay in their sections.
class TranslationListOrder {
  const TranslationListOrder({required this.pinned, required this.groups});

  final SegmentTranslation? pinned;
  final List<MapEntry<String, List<SegmentTranslation>>> groups;

  bool get isEmpty => pinned == null && groups.isEmpty;
}

/// Editions the reader is drawing for a verse under [dual]: the original
/// while it shows ([loadedTextId], the id the reader loaded, which may name
/// the text rather than its edition), and the translation layer while the
/// verse's line from it is on screen ([translationLineShown]). A translation
/// that failed to load, or has no line for the verse, leaves the original
/// drawn in its place, so it is not counted. The versions sheet leaves these
/// out, since the person is already reading them.
Set<String> readerShownEditionIds(
  ReaderDualLayoutSettings dual, {
  required String loadedTextId,
  required bool translationLineShown,
}) {
  final translationId = dual.secondary.versionId;
  final translationShown =
      dual.secondaryEnabled && translationId != null && translationLineShown;
  return {
    if (dual.originalVisible || !translationShown)
      dual.primary.versionId ?? loadedTextId,
    if (translationShown) translationId,
  };
}

TranslationListOrder orderTranslations({
  required List<SegmentTranslation> translations,
  required String textLanguage,
  String? translationTextId,
  Set<String> hiddenEditionIds = const {},
}) {
  // A loaded id may name the text instead of the edition, so either counts.
  final shown = [
    for (final translation in translations)
      if (!hiddenEditionIds.contains(translation.editionId) &&
          !hiddenEditionIds.contains(translation.textId))
        translation,
  ];

  final id = translationTextId?.trim();
  SegmentTranslation? pinned;
  if (id != null && id.isNotEmpty) {
    for (final translation in shown) {
      if (translation.textId == id) {
        pinned = translation;
        break;
      }
    }
  }

  final grouped = <String, List<SegmentTranslation>>{};
  for (final translation in shown) {
    if (identical(translation, pinned)) continue;
    grouped.putIfAbsent(translation.language, () => []).add(translation);
  }
  final groups = grouped.entries.toList();
  groups.sort((a, b) {
    final aFirst = a.key == textLanguage ? 0 : 1;
    final bFirst = b.key == textLanguage ? 0 : 1;
    if (aFirst != bFirst) return aFirst.compareTo(bFirst);
    return a.key.compareTo(b.key);
  });
  return TranslationListOrder(pinned: pinned, groups: groups);
}
