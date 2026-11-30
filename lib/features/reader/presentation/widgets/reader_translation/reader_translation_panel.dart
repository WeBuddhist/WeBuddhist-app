import 'package:flutter/material.dart';
import 'package:flutter_pecha/core/extensions/context_ext.dart';
import 'package:flutter_pecha/features/reader/presentation/providers/reader_dual_settings_provider.dart';
import 'package:flutter_pecha/features/reader/data/models/reader_slot_config.dart';
import 'package:flutter_pecha/features/reader/data/models/secondary_reader_state.dart';
import 'package:flutter_pecha/features/reader/presentation/providers/reader_notifier.dart';
import 'package:flutter_pecha/features/reader/presentation/providers/reader_secondary_content_provider.dart';
import 'package:flutter_pecha/features/reader/presentation/widgets/reader_content/interlinear_segment_item.dart'
    show interlinearTranslationFor;
import 'package:flutter_pecha/features/reader/presentation/widgets/reader_commentary/commentary_skeleton.dart';
import 'package:flutter_pecha/features/reader/presentation/widgets/reader_panels/reader_panel_constants.dart';
import 'package:flutter_pecha/features/reader/presentation/widgets/reader_panels/reader_resource_list.dart';
import 'package:flutter_pecha/features/reader/presentation/widgets/reader_translation/translation_list_order.dart';
import 'package:flutter_pecha/features/texts/data/models/translation/segment_translation.dart';
import 'package:flutter_pecha/features/texts/presentation/providers/segment_provider.dart';
import 'package:flutter_pecha/shared/utils/helper_functions.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// The verse sheet's Versions tab, or with [rootText] its Root text tab.
class ReaderTranslationPanel extends ConsumerWidget {
  final String segmentId;

  /// The verse's number, which the translation layer's lines are keyed by.
  final int segmentNumber;
  final String textLanguage;
  final ReaderParams params;

  /// Shows the root work of a commentary instead of the versions.
  final bool rootText;

  const ReaderTranslationPanel({
    super.key,
    required this.segmentId,
    required this.segmentNumber,
    required this.textLanguage,
    required this.params,
    this.rootText = false,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final provider =
        rootText
            ? segmentRootTextsFutureProvider(segmentId)
            : segmentTranslationsFutureProvider(segmentId);
    final segmentTranslations = ref.watch(provider);
    // The sheet offers other versions to compare, so the ones on the page
    // (the original, the translation layer) are left out. The loaded id is
    // the edition the reader loaded, which navigation's language can make
    // another than the one it was opened with.
    final loadedId = ref.watch(
      readerNotifierProvider(params).select((s) => s.textDetail?.id),
    );
    final dual = ref.watch(readerDualSettingsProvider(params.settingsScope));
    final hiddenEditionIds = readerShownEditionIds(
      dual,
      loadedTextId: loadedId ?? params.textId,
      translationLineShown: _translationLineShown(ref, dual),
    );

    return segmentTranslations.when(
      data:
          (data) => _TranslationList(
            translations: data.translations,
            textLanguage: textLanguage,
            rootText: rootText,
            hiddenEditionIds: hiddenEditionIds,
            translationTextId:
                rootText
                    ? null
                    : params.navigationContext?.currentItem?.translationTextId,
          ),
      error:
          (error, _) => _ErrorState(
            error: error,
            onRetry: () => ref.invalidate(provider),
          ),
      loading: () => const CommentarySkeleton(),
    );
  }

  /// Whether this verse shows its line from the translation layer, as the
  /// reader draws it ([interlinearTranslationFor]). Reads the reader's own
  /// layer state and never starts a load of its own.
  bool _translationLineShown(WidgetRef ref, ReaderDualLayoutSettings dual) {
    final versionId = dual.secondary.versionId;
    if (!dual.secondaryEnabled || versionId == null) return false;
    final layer = secondaryReaderProvider(
      SecondaryReaderKey(
        textId: dual.primary.versionId ?? params.textId,
        versionId: versionId,
      ),
    );
    if (!ref.exists(layer)) return false;
    final lines = ref.watch(layer.select((s) => s.contentBySegmentNumber));
    return interlinearTranslationFor(lines, segmentNumber) != null;
  }
}

class _TranslationList extends StatelessWidget {
  const _TranslationList({
    required this.translations,
    required this.textLanguage,
    required this.rootText,
    required this.translationTextId,
    required this.hiddenEditionIds,
  });

  final List<SegmentTranslation> translations;
  final String textLanguage;
  final bool rootText;
  final String? translationTextId;
  final Set<String> hiddenEditionIds;

  @override
  Widget build(BuildContext context) {
    final order = orderTranslations(
      translations: translations,
      textLanguage: textLanguage,
      translationTextId: translationTextId,
      hiddenEditionIds: hiddenEditionIds,
    );
    if (order.isEmpty) {
      return const _EmptyState();
    }
    final pinned = order.pinned;
    return ReaderResourceList(
      textLanguage: textLanguage,
      firstLanguage: pinned?.language,
      rememberAs: rootText ? 'root' : 'versions',
      entries: [
        if (pinned != null) _entry(pinned),
        for (final group in order.groups)
          for (final translation in group.value) _entry(translation),
      ],
    );
  }

  static ReaderResourceEntry _entry(SegmentTranslation translation) =>
      ReaderResourceEntry(
        content: translation.segments
            .map((s) => normalizeSegmentHtml(s.content))
            .where((s) => s.isNotEmpty)
            .join('<br><br>'),
        language: translation.language,
        title: translation.title,
        source: translation.source,
        license: translation.license,
      );
}

class _EmptyState extends StatelessWidget {
  const _EmptyState();

  @override
  Widget build(BuildContext context) {
    final localizations = context.l10n;
    final theme = Theme.of(context);
    return SingleChildScrollView(
      child: Padding(
        padding: const EdgeInsets.all(
          ReaderPanelConstants.horizontalPadding * 2,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.translate_outlined,
              size: 48,
              color: theme.colorScheme.onSurface.withValues(alpha: 0.5),
            ),
            const SizedBox(height: 12),
            Text(
              localizations.no_translation,
              style: theme.textTheme.titleSmall?.copyWith(
                color: theme.colorScheme.onSurface.withValues(alpha: 0.7),
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}

class _ErrorState extends StatelessWidget {
  final Object error;
  final VoidCallback onRetry;

  const _ErrorState({required this.error, required this.onRetry});

  @override
  Widget build(BuildContext context) {
    final localizations = context.l10n;
    final theme = Theme.of(context);
    return SingleChildScrollView(
      child: Padding(
        padding: const EdgeInsets.all(
          ReaderPanelConstants.horizontalPadding * 2,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.error_outline, size: 48, color: theme.colorScheme.error),
            const SizedBox(height: 16),
            Text(
              localizations.something_went_wrong,
              style: theme.textTheme.titleSmall,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 8),
            Text(
              error.toString(),
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurface.withValues(alpha: 0.7),
              ),
              textAlign: TextAlign.center,
              maxLines: 3,
              overflow: TextOverflow.ellipsis,
            ),
            const SizedBox(height: 16),
            ElevatedButton.icon(
              onPressed: onRetry,
              icon: const Icon(Icons.refresh, size: 18),
              label: Text(localizations.retry),
            ),
          ],
        ),
      ),
    );
  }
}
