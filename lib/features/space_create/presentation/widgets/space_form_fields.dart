import 'package:flutter/material.dart';
import 'package:flutter_pecha/core/constants/app_assets.dart';
import 'package:flutter_pecha/core/extensions/context_ext.dart';
import 'package:flutter_pecha/core/widgets/cached_network_image_widget.dart';
import 'package:flutter_pecha/features/space_create/domain/space_create_draft.dart';
import 'package:flutter_pecha/features/space_create/presentation/widgets/space_form_widgets.dart';

/// The parts the Create practice space (Figma 03) and Edit space (05.a)
/// forms share.

/// Figma "Top bar": back chevron and the title, 44 tall.
class SpaceTopBar extends StatelessWidget {
  const SpaceTopBar({super.key, required this.title, required this.onBack});

  final String title;
  final VoidCallback? onBack;

  @override
  Widget build(BuildContext context) {
    final colors = SpaceFormColors.of(context);
    return SizedBox(
      height: 44,
      child: Row(
        children: [
          const SizedBox(width: 8),
          IconButton(
            onPressed: onBack,
            tooltip: MaterialLocalizations.of(context).backButtonTooltip,
            icon: Icon(
              AppAssets.caretLeft,
              size: 24,
              color: colors.textPrimary,
            ),
          ),
          Expanded(
            child: Text(
              title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 18,
                height: 22 / 18,
                fontWeight: FontWeight.w600,
                color: colors.textPrimary,
              ),
            ),
          ),
          const SizedBox(width: 20),
        ],
      ),
    );
  }
}

/// A picked or stored logo or banner.
class SpaceImageView extends StatelessWidget {
  const SpaceImageView({super.key, required this.image});

  final SpaceImage image;

  @override
  Widget build(BuildContext context) {
    return switch (image) {
      SpaceImageFile(:final file) => Image.file(file, fit: BoxFit.cover),
      SpaceImagePreset(:final preset) => Image.asset(
        preset.assetPath,
        fit: BoxFit.cover,
      ),
      SpaceImageRemote(:final url) => CachedNetworkImageWidget(
        imageUrl: url,
        fit: BoxFit.cover,
        errorWidget: ColoredBox(color: SpaceFormColors.of(context).stroke),
      ),
    };
  }
}

/// "Logo": an 80px circle and "Change logo".
class SpaceLogoField extends StatelessWidget {
  const SpaceLogoField({
    super.key,
    required this.image,
    required this.onChange,
  });

  final SpaceImage image;
  final VoidCallback? onChange;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SpaceFieldLabel(l10n.space_create_logo),
        const SizedBox(height: 12),
        GestureDetector(
          onTap: onChange,
          child: ClipOval(
            child: SizedBox.square(
              dimension: 80,
              child: SpaceImageView(image: image),
            ),
          ),
        ),
        const SizedBox(height: 12),
        SpacePillButton(
          label: l10n.space_create_change_logo,
          onPressed: onChange,
        ),
      ],
    );
  }
}

/// "Banner (Optional)": the wide image and "Change banner". Null [image]
/// is a space without one, shown as an empty frame.
///
/// [label] and [changeLabel] rename it for another wide image, such as an
/// accumulator's required "Cover image" ([optional] false).
class SpaceBannerField extends StatelessWidget {
  const SpaceBannerField({
    super.key,
    required this.image,
    required this.onChange,
    this.label,
    this.changeLabel,
    this.optional = true,
    this.errorText,
  });

  final SpaceImage? image;
  final VoidCallback? onChange;
  final String? label;
  final String? changeLabel;
  final bool optional;

  /// Shown under the button, such as a missing required image.
  final String? errorText;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final colors = SpaceFormColors.of(context);
    final image = this.image;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SpaceFieldLabel(
          label ?? l10n.space_create_banner,
          optionalSuffix: optional ? l10n.space_create_optional : null,
          required: !optional,
        ),
        const SizedBox(height: 12),
        GestureDetector(
          onTap: onChange,
          child: ClipRRect(
            borderRadius: BorderRadius.circular(8),
            // 350 × 100.33 in the design.
            child: AspectRatio(
              aspectRatio: 350 / 100.33,
              child:
                  image == null
                      ? DecoratedBox(
                        decoration: BoxDecoration(
                          color: colors.container,
                          border: Border.all(color: colors.stroke),
                          borderRadius: BorderRadius.circular(8),
                        ),
                      )
                      : SpaceImageView(image: image),
            ),
          ),
        ),
        const SizedBox(height: 12),
        SpacePillButton(
          label: changeLabel ?? l10n.space_create_change_banner,
          onPressed: onChange,
        ),
        if (errorText != null) ...[
          const SizedBox(height: 6),
          Text(
            errorText!,
            style: TextStyle(
              fontSize: 12,
              color: Theme.of(context).colorScheme.error,
            ),
          ),
        ],
      ],
    );
  }
}

/// Figma "Language tabs": underlined tabs with "+ Add language" after them.
class SpaceLanguageTabs extends StatelessWidget {
  const SpaceLanguageTabs({
    super.key,
    required this.languages,
    required this.active,
    required this.labelFor,
    required this.onSelect,
    required this.onAdd,
  });

  final List<String> languages;
  final String active;
  final String Function(String code) labelFor;
  final ValueChanged<String> onSelect;
  final VoidCallback? onAdd;

  @override
  Widget build(BuildContext context) {
    final colors = SpaceFormColors.of(context);
    return DecoratedBox(
      decoration: BoxDecoration(
        border: Border(bottom: BorderSide(color: colors.stroke)),
      ),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            for (final code in languages) ...[
              _LanguageTab(
                label: labelFor(code),
                active: code == active,
                onTap: () => onSelect(code),
              ),
              const SizedBox(width: 24),
            ],
            GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: onAdd,
              child: Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: Row(
                  children: [
                    Icon(AppAssets.plus, size: 16, color: colors.textSecondary),
                    const SizedBox(width: 4),
                    Text(
                      context.l10n.space_create_add_language,
                      style: TextStyle(
                        fontSize: 14,
                        height: 18 / 14,
                        color: colors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _LanguageTab extends StatelessWidget {
  const _LanguageTab({
    required this.label,
    required this.active,
    required this.onTap,
  });

  final String label;
  final bool active;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = SpaceFormColors.of(context);
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: IntrinsicWidth(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              label,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 14,
                height: 18 / 14,
                fontWeight: FontWeight.w500,
                color: active ? colors.textPrimary : colors.textSecondary,
              ),
            ),
            const SizedBox(height: 8),
            Container(
              height: 2,
              color: active ? colors.primaryFill : Colors.transparent,
            ),
          ],
        ),
      ),
    );
  }
}

/// The active language's title, and its description below, on a white
/// card. The create form passes a plain box as [description]; the edit form
/// passes the markdown editor.
class SpaceLanguageCard extends StatelessWidget {
  const SpaceLanguageCard({
    super.key,
    required this.languageName,
    required this.title,
    required this.enabled,
    required this.titleError,
    required this.onTitleChanged,
    required this.description,
    this.descriptionRequired = false,
  });

  final String languageName;
  final TextEditingController title;
  final bool enabled;
  final String? titleError;
  final VoidCallback onTitleChanged;
  final Widget description;

  /// Marks the title and the description with "*", as an accumulator's
  /// both are; otherwise the description reads "(Optional)".
  final bool descriptionRequired;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final colors = SpaceFormColors.of(context);
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: colors.container,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SpaceFieldLabel(
            l10n.space_create_title_label(languageName),
            required: descriptionRequired,
          ),
          const SizedBox(height: 6),
          TextField(
            controller: title,
            enabled: enabled,
            maxLength: 255,
            textCapitalization: TextCapitalization.sentences,
            textInputAction: TextInputAction.next,
            onChanged: (_) => onTitleChanged(),
            style: TextStyle(
              fontSize: 16,
              height: 20 / 16,
              color: colors.textPrimary,
            ),
            decoration: spaceInputDecoration(
              context,
              errorText: titleError,
            ).copyWith(counterText: ''),
          ),
          const SizedBox(height: 16),
          SpaceFieldLabel(
            l10n.space_create_description_label(languageName),
            optionalSuffix:
                descriptionRequired ? null : l10n.space_create_optional,
            required: descriptionRequired,
          ),
          const SizedBox(height: 6),
          description,
        ],
      ),
    );
  }
}

/// The create form's description: a plain multi-line box.
class SpacePlainDescriptionField extends StatelessWidget {
  const SpacePlainDescriptionField({
    super.key,
    required this.controller,
    required this.enabled,
  });

  final TextEditingController controller;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    final colors = SpaceFormColors.of(context);
    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 160),
      child: TextField(
        controller: controller,
        enabled: enabled,
        minLines: 7,
        maxLines: null,
        keyboardType: TextInputType.multiline,
        textCapitalization: TextCapitalization.sentences,
        style: TextStyle(
          fontSize: 16,
          height: 20 / 16,
          color: colors.textPrimary,
        ),
        decoration: spaceInputDecoration(
          context,
          hint: context.l10n.space_create_description_hint,
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 16,
            vertical: 14,
          ),
        ),
      ),
    );
  }
}
