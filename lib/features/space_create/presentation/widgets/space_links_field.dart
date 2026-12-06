import 'package:flutter/material.dart';
import 'package:flutter_pecha/core/constants/app_assets.dart';
import 'package:flutter_pecha/core/extensions/context_ext.dart';
import 'package:flutter_pecha/features/group_profile/presentation/utils/group_profile_link_utils.dart';
import 'package:flutter_pecha/features/space_create/domain/space_manage_models.dart';
import 'package:flutter_pecha/features/space_create/presentation/widgets/space_form_widgets.dart';

/// One link being edited: its type and the URL typed for it.
class SpaceLinkDraft {
  SpaceLinkDraft({required this.platform, String url = ''})
    : url = TextEditingController(text: url);

  String platform;
  final TextEditingController url;

  SpaceSocialLink toLink() => SpaceSocialLink(
    platform: platform,
    url: SpaceLinkPlatforms.normalized(platform, url.text),
  );

  bool get isValid => SpaceLinkPlatforms.isValid(platform, url.text);

  void dispose() => url.dispose();
}

/// Figma "Links (Optional) · Website & socials" with "+ Add link", and a
/// "Links / Link row" card per link: pick the type, paste the URL, × removes.
class SpaceLinksField extends StatelessWidget {
  const SpaceLinksField({
    super.key,
    required this.links,
    required this.enabled,
    required this.showErrors,
    required this.onAdd,
    required this.onRemove,
    required this.onPlatformChanged,
    required this.onUrlChanged,
  });

  final List<SpaceLinkDraft> links;
  final bool enabled;

  /// Marks the links that cannot be saved, once a save was tried.
  final bool showErrors;
  final VoidCallback onAdd;
  final ValueChanged<SpaceLinkDraft> onRemove;
  final void Function(SpaceLinkDraft link, String platform) onPlatformChanged;
  final VoidCallback onUrlChanged;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final colors = SpaceFormColors.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SpaceFieldLabel(
                    l10n.space_edit_links,
                    optionalSuffix: l10n.space_create_optional,
                    fontWeight: FontWeight.w600,
                  ),
                  const SizedBox(height: 2),
                  Text(
                    l10n.space_edit_links_subtitle,
                    style: TextStyle(
                      fontSize: 12,
                      height: 1.35,
                      color: colors.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 12),
            SpacePillButton(
              label: l10n.space_edit_add_link,
              onPressed: enabled ? onAdd : null,
            ),
          ],
        ),
        for (final link in links) ...[
          const SizedBox(height: 12),
          _LinkCard(
            key: ObjectKey(link),
            link: link,
            enabled: enabled,
            error:
                showErrors && !link.isValid
                    ? l10n.space_edit_link_invalid
                    : null,
            onRemove: () => onRemove(link),
            onPlatformChanged: (value) => onPlatformChanged(link, value),
            onUrlChanged: onUrlChanged,
          ),
        ],
      ],
    );
  }
}

class _LinkCard extends StatelessWidget {
  const _LinkCard({
    super.key,
    required this.link,
    required this.enabled,
    required this.error,
    required this.onRemove,
    required this.onPlatformChanged,
    required this.onUrlChanged,
  });

  final SpaceLinkDraft link;
  final bool enabled;
  final String? error;
  final VoidCallback onRemove;
  final ValueChanged<String> onPlatformChanged;
  final VoidCallback onUrlChanged;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final colors = SpaceFormColors.of(context);
    final labelStyle = TextStyle(
      fontSize: 12,
      height: 1.35,
      fontWeight: FontWeight.w500,
      color: colors.textSecondary,
    );
    final valueStyle = TextStyle(
      fontSize: 15,
      height: 1.35,
      color: colors.textPrimary,
    );

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: colors.container,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: colors.stroke),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(l10n.space_edit_link_type, style: labelStyle),
                  const SizedBox(height: 6),
                  _PlatformPicker(
                    value: link.platform,
                    enabled: enabled,
                    style: valueStyle,
                    onChanged: onPlatformChanged,
                  ),
                ],
              ),
              const Spacer(),
              SizedBox(
                width: 28,
                height: 48,
                child: IconButton(
                  onPressed: enabled ? onRemove : null,
                  tooltip: l10n.space_edit_remove_link,
                  padding: EdgeInsets.zero,
                  icon: Icon(AppAssets.x, size: 20, color: colors.textPrimary),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(l10n.space_edit_link_url, style: labelStyle),
          const SizedBox(height: 6),
          TextField(
            controller: link.url,
            enabled: enabled,
            autocorrect: false,
            keyboardType:
                link.platform == SpaceLinkPlatforms.email
                    ? TextInputType.emailAddress
                    : TextInputType.url,
            onChanged: (_) => onUrlChanged(),
            style: valueStyle,
            decoration: spaceInputDecoration(
              context,
              hint: 'https://…',
              errorText: error,
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 12,
                vertical: 14,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// The link type, 124 wide and 48 tall, opening a menu of the types.
class _PlatformPicker extends StatelessWidget {
  const _PlatformPicker({
    required this.value,
    required this.enabled,
    required this.style,
    required this.onChanged,
  });

  final String value;
  final bool enabled;
  final TextStyle style;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    final colors = SpaceFormColors.of(context);
    return PopupMenuButton<String>(
      enabled: enabled,
      initialValue: value,
      onSelected: onChanged,
      color: colors.container,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      position: PopupMenuPosition.under,
      itemBuilder:
          (context) => [
            for (final platform in SpaceLinkPlatforms.all)
              PopupMenuItem(
                value: platform,
                child: Row(
                  children: [
                    Icon(
                      GroupProfileLinkUtils.iconForPlatform(platform),
                      size: 20,
                      color: colors.textPrimary,
                    ),
                    const SizedBox(width: 12),
                    Text(
                      GroupProfileLinkUtils.labelForPlatform(platform, context),
                      style: style,
                    ),
                  ],
                ),
              ),
          ],
      child: Container(
        width: 124,
        height: 48,
        padding: const EdgeInsets.symmetric(horizontal: 12),
        decoration: BoxDecoration(
          color: colors.container,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: colors.stroke),
        ),
        child: Row(
          children: [
            Expanded(
              child: Text(
                GroupProfileLinkUtils.labelForPlatform(value, context),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: style,
              ),
            ),
            const SizedBox(width: 6),
            Icon(AppAssets.caretDown, size: 20, color: colors.textPrimary),
          ],
        ),
      ),
    );
  }
}
