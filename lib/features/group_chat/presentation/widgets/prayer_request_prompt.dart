import 'package:flutter/material.dart';
import 'package:flutter_pecha/core/constants/app_assets.dart';
import 'package:flutter_pecha/core/extensions/context_ext.dart';
import 'package:flutter_pecha/core/theme/app_colors.dart';
import 'package:flutter_pecha/features/group_chat/presentation/widgets/prayer_voice_controls.dart';

/// Looks like the composer pill but only opens the new-request sheet; its
/// mic, when given, opens the sheet already recording.
class PrayerRequestPrompt extends StatelessWidget {
  const PrayerRequestPrompt({
    super.key,
    required this.hintText,
    required this.onTap,
    this.onMic,
  });

  final String hintText;
  final VoidCallback? onTap;

  /// Null hides the mic: no speech-to-text worker is configured.
  final VoidCallback? onMic;

  static const double _height = 44;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final borderColor = isDark ? AppColors.grey800 : AppColors.grey300;
    final fillColor =
        isDark ? AppColors.surfaceVariantDark : AppColors.surfaceWhite;
    final foreground =
        isDark ? AppColors.textTertiaryDark : AppColors.textSecondary;

    final prompt = Semantics(
      button: true,
      label: hintText,
      child: Material(
        color: fillColor,
        shape: StadiumBorder(side: BorderSide(color: borderColor)),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: SizedBox(
            height: _height,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14),
              child: Row(
                children: [
                  Icon(AppAssets.plus, size: 18, color: foreground),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      hintText,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      strutStyle: context.tibetanStrutStyle(15, compact: true),
                      style: TextStyle(fontSize: 15, color: foreground),
                    ),
                  ),
                  // Room for the mic, which sits on top of the pill.
                  if (onMic != null) const SizedBox(width: 30),
                ],
              ),
            ),
          ),
        ),
      ),
    );
    final mic = onMic;
    if (mic == null) return prompt;
    return Stack(
      alignment: Alignment.centerRight,
      children: [
        prompt,
        Padding(
          padding: const EdgeInsets.only(right: 4),
          child: PrayerMicButton(
            size: 36,
            onPressed: mic,
            tooltip: context.l10n.event_prayer_voice_start,
          ),
        ),
      ],
    );
  }
}
