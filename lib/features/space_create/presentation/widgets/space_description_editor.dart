import 'package:flutter/material.dart';
import 'package:flutter_pecha/core/constants/app_assets.dart';
import 'package:flutter_pecha/core/extensions/context_ext.dart';
import 'package:flutter_pecha/features/group_profile/presentation/utils/markdown_editing.dart';
import 'package:flutter_pecha/features/group_profile/presentation/widgets/group_event_markdown_editor.dart';
import 'package:flutter_pecha/features/plans/presentation/widgets/plan_inline_markdown_view.dart';
import 'package:flutter_pecha/features/space_create/presentation/widgets/space_form_widgets.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

/// Figma "Description editor": markdown underneath, as Studio stores it.
/// Writing shows the text with a formatting toolbar; the eye switches to a
/// preview that renders the formatting. A line below says so.
class SpaceDescriptionEditor extends StatefulWidget {
  const SpaceDescriptionEditor({
    super.key,
    required this.controller,
    required this.enabled,
  });

  final TextEditingController controller;
  final bool enabled;

  @override
  State<SpaceDescriptionEditor> createState() => _SpaceDescriptionEditorState();
}

class _SpaceDescriptionEditorState extends State<SpaceDescriptionEditor> {
  final _focusNode = FocusNode();
  bool _preview = false;

  @override
  void dispose() {
    _focusNode.dispose();
    super.dispose();
  }

  void _apply(TextEditingValue Function(TextEditingValue) edit) {
    widget.controller.value = edit(widget.controller.value);
    _focusNode.requestFocus();
  }

  Future<void> _insertLink() async {
    final selection = widget.controller.selection;
    final text = widget.controller.text;
    final selected =
        selection.isValid && !selection.isCollapsed
            ? text.substring(selection.start, selection.end)
            : '';
    final link = await MarkdownLinkDialog.show(context, initialLabel: selected);
    if (link == null || !mounted) return;
    _apply(
      (value) => MarkdownEditing.link(value, label: link.$1, url: link.$2),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final colors = SpaceFormColors.of(context);
    final textStyle = TextStyle(
      fontSize: 16,
      height: 20 / 16,
      color: colors.textPrimary,
    );
    final content = widget.controller.text.trim();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          clipBehavior: Clip.antiAlias,
          decoration: BoxDecoration(
            color: colors.container,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: colors.stroke),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _Toolbar(
                preview: _preview,
                enabled: widget.enabled,
                onBold: () => _apply(MarkdownEditing.bold),
                onItalic: () => _apply(MarkdownEditing.italic),
                onHeading: () => _apply(MarkdownEditing.heading),
                onBullets: () => _apply(MarkdownEditing.bulletList),
                onNumbers: () => _apply(MarkdownEditing.numberedList),
                onLink: _insertLink,
                onTogglePreview: () => setState(() => _preview = !_preview),
              ),
              ConstrainedBox(
                constraints: const BoxConstraints(minHeight: 160),
                child:
                    _preview
                        ? Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 14,
                          ),
                          child:
                              content.isEmpty
                                  ? Text(
                                    l10n.group_event_preview_empty,
                                    style: textStyle.copyWith(
                                      color: colors.textSecondary,
                                    ),
                                  )
                                  : PlanInlineMarkdownView(
                                    content: content,
                                    fontSize: 16,
                                  ),
                        )
                        : TextField(
                          controller: widget.controller,
                          focusNode: _focusNode,
                          enabled: widget.enabled,
                          minLines: 6,
                          maxLines: null,
                          keyboardType: TextInputType.multiline,
                          textCapitalization: TextCapitalization.sentences,
                          style: textStyle,
                          decoration: InputDecoration(
                            hintText: l10n.space_create_description_hint,
                            hintStyle: textStyle.copyWith(
                              color: colors.textSecondary,
                            ),
                            filled: false,
                            border: InputBorder.none,
                            enabledBorder: InputBorder.none,
                            focusedBorder: InputBorder.none,
                            disabledBorder: InputBorder.none,
                            contentPadding: const EdgeInsets.symmetric(
                              horizontal: 16,
                              vertical: 14,
                            ),
                          ),
                        ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 6),
        Text(
          l10n.space_edit_markdown_hint,
          style: TextStyle(fontSize: 12, color: colors.textSecondary),
        ),
      ],
    );
  }
}

class _Toolbar extends StatelessWidget {
  const _Toolbar({
    required this.preview,
    required this.enabled,
    required this.onBold,
    required this.onItalic,
    required this.onHeading,
    required this.onBullets,
    required this.onNumbers,
    required this.onLink,
    required this.onTogglePreview,
  });

  final bool preview;
  final bool enabled;
  final VoidCallback onBold;
  final VoidCallback onItalic;
  final VoidCallback onHeading;
  final VoidCallback onBullets;
  final VoidCallback onNumbers;
  final VoidCallback onLink;
  final VoidCallback onTogglePreview;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final colors = SpaceFormColors.of(context);
    // Formatting only applies while writing.
    final format = enabled && !preview;
    Widget button(IconData icon, String tooltip, VoidCallback onTap) {
      return IconButton(
        onPressed: format ? onTap : null,
        tooltip: tooltip,
        icon: Icon(icon, size: 20),
        color: colors.textPrimary,
        disabledColor: colors.stroke,
        visualDensity: VisualDensity.compact,
        constraints: const BoxConstraints(minWidth: 40, minHeight: 36),
      );
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
      decoration: BoxDecoration(
        color: colors.sheetFooter,
        border: Border(bottom: BorderSide(color: colors.stroke)),
      ),
      child: Row(
        children: [
          button(AppAssets.textBold, l10n.group_event_format_bold, onBold),
          button(
            AppAssets.textItalic,
            l10n.group_event_format_italic,
            onItalic,
          ),
          button(
            AppAssets.textHeading,
            l10n.group_event_format_heading,
            onHeading,
          ),
          button(
            AppAssets.listBullets,
            l10n.group_event_format_bullet_list,
            onBullets,
          ),
          button(
            AppAssets.listNumbers,
            l10n.group_event_format_numbered_list,
            onNumbers,
          ),
          button(AppAssets.link, l10n.group_event_format_link, onLink),
          const Spacer(),
          IconButton(
            onPressed: onTogglePreview,
            tooltip:
                preview ? l10n.group_event_write : l10n.group_event_preview,
            isSelected: preview,
            icon: Icon(PhosphorIconsRegular.eye, color: colors.textPrimary),
            selectedIcon: Icon(
              PhosphorIconsFill.eye,
              color: colors.primaryFill,
            ),
            visualDensity: VisualDensity.compact,
            constraints: const BoxConstraints(minWidth: 40, minHeight: 36),
          ),
        ],
      ),
    );
  }
}
