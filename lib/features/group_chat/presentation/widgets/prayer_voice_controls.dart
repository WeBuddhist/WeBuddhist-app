import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_pecha/core/constants/app_assets.dart';
import 'package:flutter_pecha/core/extensions/context_ext.dart';
import 'package:flutter_pecha/core/theme/app_colors.dart';
import 'package:flutter_pecha/features/group_chat/presentation/utils/prayer_voice_recorder.dart';

/// Deep plum of the design's voice controls (Figma `buttons/active-secondary`).
const Color prayerVoiceAccent = AppColors.myPracticesBackground;

/// The round mic button of voice prayer requests.
class PrayerMicButton extends StatelessWidget {
  const PrayerMicButton({
    super.key,
    required this.onPressed,
    required this.tooltip,
    this.size = 40,
    this.iconSize,
    this.off = false,
  });

  final VoidCallback? onPressed;
  final String tooltip;
  final double size;

  /// The icon inside the circle; a little under half of [size] when null.
  final double? iconSize;

  /// The microphone was refused; shows the crossed-out mic.
  final bool off;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      // One node for the button: its label, and the tap the hidden InkWell
      // would have offered to VoiceOver and TalkBack.
      child: Semantics(
        button: true,
        enabled: onPressed != null,
        label: tooltip,
        onTap: onPressed,
        excludeSemantics: true,
        child: Material(
          color:
              onPressed == null
                  ? prayerVoiceAccent.withValues(alpha: 0.4)
                  : prayerVoiceAccent,
          shape: const CircleBorder(),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onPressed,
            child: SizedBox(
              width: size,
              height: size,
              child: Icon(
                off ? AppAssets.microphoneSlash : AppAssets.microphone,
                size: iconSize ?? size * 0.45,
                color: AppColors.onPrimary,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Under the request text while nothing is recording: a hint and the mic.
class PrayerVoiceToolbar extends StatelessWidget {
  const PrayerVoiceToolbar({
    super.key,
    required this.hint,
    required this.onMic,
    required this.isDark,
    this.micOff = false,
    this.isError = false,
  });

  final String hint;
  final VoidCallback? onMic;
  final bool isDark;
  final bool micOff;

  /// [hint] says why the last recording gave no text.
  final bool isError;

  @override
  Widget build(BuildContext context) {
    final hintColor =
        isDark ? AppColors.textTertiaryDark : AppColors.textSecondary;
    return Row(
      children: [
        Expanded(
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: onMic,
            child: Text(
              hint,
              textAlign: TextAlign.end,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              strutStyle: context.tibetanStrutStyle(12, compact: true),
              style: TextStyle(
                fontSize: 12,
                color: isError ? AppColors.error : hintColor,
              ),
            ),
          ),
        ),
        const SizedBox(width: 10),
        PrayerMicButton(
          onPressed: onMic,
          off: micOff,
          tooltip: context.l10n.event_prayer_voice_start,
        ),
      ],
    );
  }
}

/// While recording: time, a live waveform, discard and done.
class PrayerVoiceRecordingBar extends StatelessWidget {
  const PrayerVoiceRecordingBar({
    super.key,
    required this.recorder,
    required this.onCancel,
    required this.onDone,
    required this.isDark,
  });

  final PrayerVoiceRecorder recorder;
  final VoidCallback onCancel;
  final VoidCallback onDone;
  final bool isDark;

  @override
  Widget build(BuildContext context) {
    final muted = isDark ? AppColors.textTertiaryDark : AppColors.textSecondary;
    final remaining = recorder.remaining;
    final countingDown = remaining <= PrayerVoiceRecorder.countdownFrom;
    final timeText =
        countingDown
            ? context.l10n.event_prayer_voice_seconds_left(
              remaining.inSeconds.clamp(0, 60),
            )
            : _clock(recorder.elapsed);
    return SizedBox(
      height: 36,
      child: LayoutBuilder(
        builder: (context, constraints) {
          // The two buttons and their gaps never shrink. The time takes what
          // it needs up to most of the rest, so a long translation or large
          // text ellipsizes instead of pushing done off the row; the
          // waveform drops bars to fit what is left.
          final free = math.max(0.0, constraints.maxWidth - _buttonsWidth);
          return Row(
            children: [
              ConstrainedBox(
                constraints: BoxConstraints(maxWidth: free * 0.7),
                child: Text(
                  timeText,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 12,
                    fontFeatures: const [FontFeature.tabularFigures()],
                    color: countingDown ? AppColors.error : muted,
                  ),
                ),
              ),
              Expanded(
                child: Align(
                  alignment: AlignmentDirectional.centerEnd,
                  child: _Waveform(levels: recorder.levels, color: muted),
                ),
              ),
              const SizedBox(width: _gap),
              _SquareButton(
                icon: AppAssets.x,
                tooltip: context.l10n.event_prayer_voice_cancel,
                background: isDark ? AppColors.grey900 : AppColors.grey100,
                foreground:
                    isDark ? AppColors.textPrimaryDark : AppColors.grey900,
                onPressed: onCancel,
              ),
              const SizedBox(width: _gap),
              _SquareButton(
                icon: AppAssets.check,
                tooltip: context.l10n.event_prayer_voice_done,
                background: prayerVoiceAccent,
                foreground: AppColors.onPrimary,
                onPressed: onDone,
              ),
            ],
          );
        },
      ),
    );
  }

  static const double _gap = 10;

  /// Waveform gap, discard, gap, done.
  static const double _buttonsWidth = _gap * 3 + _SquareButton.size * 2;

  static String _clock(Duration d) {
    final seconds = d.inSeconds.remainder(60).toString().padLeft(2, '0');
    return '${d.inMinutes}:$seconds';
  }
}

/// While the worker turns the recording into text.
class PrayerVoiceTranscribing extends StatelessWidget {
  const PrayerVoiceTranscribing({super.key, required this.isDark});

  final bool isDark;

  @override
  Widget build(BuildContext context) {
    final muted = isDark ? AppColors.textTertiaryDark : AppColors.textSecondary;
    return SizedBox(
      height: 36,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.end,
        children: [
          SizedBox(
            width: 14,
            height: 14,
            child: CircularProgressIndicator(strokeWidth: 2, color: muted),
          ),
          const SizedBox(width: 8),
          Flexible(
            child: Text(
              context.l10n.event_prayer_voice_transcribing,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              strutStyle: context.tibetanStrutStyle(12, compact: true),
              style: TextStyle(fontSize: 12, color: muted),
            ),
          ),
        ],
      ),
    );
  }
}

class _Waveform extends StatelessWidget {
  const _Waveform({required this.levels, required this.color});

  final List<double> levels;
  final Color color;

  static const double _height = 24;
  static const double _barWidth = 2;
  static const double _barGap = 4;

  @override
  Widget build(BuildContext context) {
    return ExcludeSemantics(
      child: SizedBox(
        height: _height,
        child: LayoutBuilder(
          builder: (context, constraints) {
            // The newest levels that fit; none on a very narrow row.
            final fit =
                ((constraints.maxWidth + _barGap) / (_barWidth + _barGap))
                    .floor();
            final shown = levels.sublist(
              levels.length - fit.clamp(0, levels.length),
            );
            return Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                for (var i = 0; i < shown.length; i++) ...[
                  if (i > 0) const SizedBox(width: _barGap),
                  AnimatedContainer(
                    duration: const Duration(milliseconds: 90),
                    width: _barWidth,
                    height: 2 + (_height - 2) * shown[i],
                    decoration: BoxDecoration(
                      color: color,
                      borderRadius: BorderRadius.circular(1),
                    ),
                  ),
                ],
              ],
            );
          },
        ),
      ),
    );
  }
}

class _SquareButton extends StatelessWidget {
  const _SquareButton({
    required this.icon,
    required this.tooltip,
    required this.background,
    required this.foreground,
    required this.onPressed,
  });

  final IconData icon;
  final String tooltip;
  final Color background;
  final Color foreground;
  final VoidCallback onPressed;

  static const double size = 36;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: Semantics(
        button: true,
        label: tooltip,
        onTap: onPressed,
        excludeSemantics: true,
        child: Material(
          color: background,
          borderRadius: BorderRadius.circular(8),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onPressed,
            child: SizedBox(
              width: size,
              height: size,
              child: Icon(icon, size: 18, color: foreground),
            ),
          ),
        ),
      ),
    );
  }
}
