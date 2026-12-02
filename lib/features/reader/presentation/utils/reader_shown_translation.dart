import 'package:flutter_pecha/features/reader/data/models/reader_slot_config.dart';
import 'package:flutter_pecha/features/reader/data/models/secondary_reader_state.dart';
import 'package:flutter_pecha/features/reader/presentation/providers/reader_dual_settings_provider.dart';
import 'package:flutter_pecha/features/reader/presentation/providers/reader_notifier.dart';
import 'package:flutter_pecha/features/reader/presentation/providers/reader_secondary_content_provider.dart';
import 'package:flutter_pecha/features/reader/presentation/widgets/reader_content/interlinear_segment_item.dart'
    show interlinearTranslationFor;
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Whether the translation layer shows a line for verse [segmentNumber], or
/// is still loading the page that may hold it. A layer that failed, or has no
/// line for the verse, shows nothing.
bool readerShowsTranslationLine(SecondaryReaderState layer, int segmentNumber) =>
    layer.isPending(segmentNumber) ||
    interlinearTranslationFor(layer.contentBySegmentNumber, segmentNumber) !=
        null;

/// The edition the reader shows as verse [segmentNumber]'s translation, or
/// null. The verse sheet's Versions leave it out: it is already on the page.
/// Set [watch] in build. Uses the reader's own layer and never starts one,
/// which would load from the text's start.
String? readerShownTranslationId(
  WidgetRef ref, {
  required ReaderParams params,
  required int segmentNumber,
  required bool watch,
}) {
  T get<T>(ProviderListenable<T> provider) =>
      watch ? ref.watch(provider) : ref.read(provider);
  final ReaderDualLayoutSettings dual = get(
    readerDualSettingsProvider(params.settingsScope),
  );
  final versionId = dual.secondary.versionId;
  if (!dual.secondaryEnabled || versionId == null) return null;
  final layer = secondaryReaderProvider(
    SecondaryReaderKey(
      textId: dual.primary.versionId ?? params.textId,
      versionId: versionId,
    ),
  );
  if (!ref.exists(layer)) return null;
  final shown = get(
    layer.select((s) => readerShowsTranslationLine(s, segmentNumber)),
  );
  return shown ? versionId : null;
}
