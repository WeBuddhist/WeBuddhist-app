import 'package:flutter/material.dart';
import 'package:flutter_pecha/core/config/locale/locale_notifier.dart';
import 'package:flutter_pecha/core/constants/app_assets.dart';
import 'package:flutter_pecha/core/extensions/context_ext.dart';
import 'package:flutter_pecha/features/space_create/presentation/widgets/space_form_widgets.dart';
import 'package:flutter_pecha/features/space_practices/domain/space_accumulator_models.dart';
import 'package:flutter_pecha/features/space_practices/presentation/providers/space_practices_providers.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// "Search mantras": the shared library and the space's own mantras, with
/// a search box. Completes with the tapped mantra, or null when closed.
Future<SpaceMantraOption?> showSpaceMantraSheet(
  BuildContext context, {
  required String spaceId,
  String? selectedId,
}) {
  return showSpaceSheet<SpaceMantraOption>(
    context,
    builder:
        (_) => FractionallySizedBox(
          heightFactor: 0.8,
          child: _MantraSheet(spaceId: spaceId, selectedId: selectedId),
        ),
  );
}

class _MantraSheet extends ConsumerStatefulWidget {
  const _MantraSheet({required this.spaceId, this.selectedId});

  final String spaceId;
  final String? selectedId;

  @override
  ConsumerState<_MantraSheet> createState() => _MantraSheetState();
}

class _MantraSheetState extends ConsumerState<_MantraSheet> {
  final _query = TextEditingController();

  @override
  void dispose() {
    _query.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final colors = SpaceFormColors.of(context);
    final language = ref.watch(contentLanguageProvider);
    final mantras = ref.watch(spaceMantrasProvider(widget.spaceId));
    final query = _query.text.trim().toLowerCase();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SpaceSheetHeader(title: l10n.space_accumulator_mantra),
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
          child: TextField(
            controller: _query,
            autofocus: true,
            onChanged: (_) => setState(() {}),
            style: TextStyle(fontSize: 16, color: colors.textPrimary),
            decoration: spaceInputDecoration(
              context,
              hint: l10n.space_accumulator_mantra_search,
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 12,
                vertical: 14,
              ),
            ).copyWith(
              prefixIcon: Icon(
                AppAssets.search,
                size: 18,
                color: colors.textSecondary,
              ),
            ),
          ),
        ),
        Expanded(
          child: mantras.when(
            loading: () => const Center(child: CircularProgressIndicator()),
            error:
                (_, _) => _Message(
                  text: l10n.space_accumulator_mantras_load_failed,
                  action: SpacePillButton(
                    label: l10n.retry,
                    onPressed:
                        () => ref.invalidate(
                          spaceMantrasProvider(widget.spaceId),
                        ),
                  ),
                ),
            data: (options) {
              final shown = [
                for (final option in options)
                  if (query.isEmpty ||
                      option.titles.values.any(
                        (title) => title.toLowerCase().contains(query),
                      ))
                    option,
              ];
              if (shown.isEmpty) {
                return _Message(text: l10n.space_accumulator_mantra_empty);
              }
              return ListView.separated(
                padding: EdgeInsets.only(
                  bottom: 16 + MediaQuery.viewPaddingOf(context).bottom,
                ),
                itemCount: shown.length,
                separatorBuilder:
                    (_, _) => Divider(
                      height: 1,
                      indent: 20,
                      endIndent: 20,
                      color: colors.stroke,
                    ),
                itemBuilder: (context, index) {
                  final option = shown[index];
                  final selected = option.id == widget.selectedId;
                  return ListTile(
                    contentPadding: const EdgeInsets.symmetric(horizontal: 20),
                    title: Text(
                      option.titleFor(language),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight:
                            selected ? FontWeight.w600 : FontWeight.w400,
                        color: colors.textPrimary,
                      ),
                    ),
                    trailing:
                        selected
                            ? Icon(
                              Icons.check,
                              size: 20,
                              color: colors.textPrimary,
                            )
                            : null,
                    onTap: () => Navigator.of(context).pop(option),
                  );
                },
              );
            },
          ),
        ),
      ],
    );
  }
}

class _Message extends StatelessWidget {
  const _Message({required this.text, this.action});

  final String text;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    final colors = SpaceFormColors.of(context);
    final action = this.action;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              text,
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 14, color: colors.textSecondary),
            ),
            if (action != null) ...[const SizedBox(height: 12), action],
          ],
        ),
      ),
    );
  }
}
