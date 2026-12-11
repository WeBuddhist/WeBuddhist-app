import 'package:flutter/material.dart';
import 'package:flutter_pecha/core/extensions/context_ext.dart';
import 'package:flutter_pecha/core/theme/app_colors.dart';
import 'package:flutter_pecha/features/group_chat/presentation/widgets/prayer_voice_controls.dart';

/// Looks like the composer pill but only opens the new-request sheet; its
/// mic, when given, opens the sheet already recording.
///
/// Measurements follow the design's "Prayer requests · mic entry" frame.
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

  static const double _height = 48;
  static const double _micSize = 36;
  static const double _micIconSize = 20;

  /// The design's `stroke/color` and `text-color/secondary`, which
  /// [AppColors] has no equal for. The design has no dark frame.
  static const Color _stroke = Color(0xFFD3D3D3);
  static const Color _text = Color(0xFF4E4E4E);

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final borderColor = isDark ? AppColors.grey800 : _stroke;
    final foreground = isDark ? AppColors.textTertiaryDark : _text;
    final mic = onMic;

    final label = Text(
      hintText,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      strutStyle: context.tibetanStrutStyle(14, compact: true),
      style: TextStyle(fontSize: 14, height: 19.5 / 14, color: foreground),
    );

    // The pill is one button; the mic sits on it as a second one, so its
    // tap never falls through to the pill.
    return Semantics(
      button: true,
      label: hintText,
      child: Material(
        color: isDark ? AppColors.surfaceVariantDark : Colors.transparent,
        shape: StadiumBorder(side: BorderSide(color: borderColor)),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: SizedBox(
            height: _height,
            child: Padding(
              padding: const EdgeInsets.only(left: 16, right: 8),
              child: Row(
                children: [
                  Expanded(child: ExcludeSemantics(child: label)),
                  if (mic != null) ...[
                    const SizedBox(width: 8),
                    PrayerMicButton(
                      size: _micSize,
                      iconSize: _micIconSize,
                      onPressed: mic,
                      tooltip: context.l10n.event_prayer_voice_start,
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
