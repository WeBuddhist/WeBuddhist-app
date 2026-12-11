import 'package:flutter/material.dart';

/// Motion tokens for the Learn feed. Every animation here uses these, so the
/// feel is tuned in one place. With the system's reduce-motion setting on,
/// [LearnMotion.of] returns zero durations: end states stay the same.
class LearnMotion {
  const LearnMotion._(this._scale);

  final double _scale;

  /// Press, hover and colour feedback.
  static const press = Duration(milliseconds: 120);

  /// Icon swaps on the rail (like, save) and the play button appearing.
  static const appear = Duration(milliseconds: 200);

  /// Leaving: 25% shorter than [appear].
  static const leave = Duration(milliseconds: 150);

  /// Moving or resizing in place: the scrub bar thickening, the caption
  /// opening.
  static const resize = Duration(milliseconds: 250);

  /// Entrances: lands fast, settles slow.
  static const enter = Cubic(0.32, 0.72, 0, 1);

  /// Exits.
  static const exit = Cubic(0.55, 0, 1, 0.45);

  /// Changes in place.
  static const inOut = Cubic(0.77, 0, 0.175, 1);

  static LearnMotion of(BuildContext context) =>
      LearnMotion._(MediaQuery.disableAnimationsOf(context) ? 0 : 1);

  bool get reduced => _scale == 0;

  Duration call(Duration d) => _scale == 0 ? Duration.zero : d;
}

/// Colours and text styles from the Figma "Learn feed — Watch" frames.
class LearnStyle {
  LearnStyle._();

  /// Feed background behind media, and the Following empty state (#121212).
  static const background = Color(0xFF121212);

  /// Text and icon shadow over video: 0 1 4 rgba(0,0,0,.35).
  static const shadow = [
    Shadow(color: Color(0x59000000), offset: Offset(0, 1), blurRadius: 4),
  ];

  static const dimText = Color(0xA6FFFFFF); // 65%: unselected feed tab
  static const hintText = Color(0xD9FFFFFF); // 85%: scrub hint
  static const bodyDim = Color(0xB3FFFFFF); // 70%: empty-state body
  static const track = Color(0x4DFFFFFF); // 30%: progress track
  static const chipFill = Color(0xEBFFFFFF); // 92%: Full teaching chip
  static const joinFill = Color(0x2EFFFFFF); // 18%: Join pill
  static const joinBorder = Color(0xE6FFFFFF); // 90%
  static const scrim = Color(0x73000000); // 45%: play button, counter
  static const pauseDim = Color(0x40000000); // 25%: over a paused video

  /// Figma `buttons/primary-button-fill`.
  static const primaryButton = Color(0xFF4D183B);

  /// Top veil: 55% black to clear over 150pt.
  static const topVeil = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [Color(0x8C000000), Color(0x00000000)],
  );

  /// Bottom veil: clear to 80% black over the lowest 380pt.
  static const bottomVeil = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [Color(0x00000000), Color(0xCC000000)],
  );

  static TextStyle tab(BuildContext context, {required bool selected}) =>
      _base(context).copyWith(
        fontSize: 16,
        height: 20 / 16,
        fontWeight: FontWeight.w600,
        color: selected ? Colors.white : dimText,
        shadows: shadow,
      );

  /// Rail counts and labels (Caption/Medium).
  static TextStyle railLabel(BuildContext context) => _base(context).copyWith(
    fontSize: 12,
    height: 18 / 12,
    fontWeight: FontWeight.w500,
    color: Colors.white,
    shadows: shadow,
    fontFeatures: const [FontFeature.tabularFigures()],
  );

  /// Space name (Button & Tag/Small).
  static TextStyle spaceName(BuildContext context) => _base(context).copyWith(
    fontSize: 14,
    height: 18 / 14,
    fontWeight: FontWeight.w600,
    color: Colors.white,
    shadows: shadow,
  );

  /// Join pill, chip, counter (Button & Tag/X Small).
  static TextStyle smallButton(BuildContext context, {Color? color}) =>
      _base(context).copyWith(
        fontSize: 12,
        height: 16 / 12,
        fontWeight: FontWeight.w600,
        color: color ?? Colors.white,
      );

  /// Caption (Body/B3 Small).
  static TextStyle caption(BuildContext context) => _base(context).copyWith(
    fontSize: 14,
    height: 20 / 14,
    fontWeight: FontWeight.w400,
    color: Colors.white,
    shadows: shadow,
  );

  static TextStyle _base(BuildContext context) =>
      Theme.of(context).textTheme.bodyMedium ?? const TextStyle();
}

/// Small dark pill (Figma "Learn / Carousel counter"): 12pt semibold white
/// on 45% black. Also the 2x badge.
class LearnPill extends StatelessWidget {
  const LearnPill({super.key, required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: LearnStyle.scrim,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        child: Text(
          label,
          style: LearnStyle.smallButton(
            context,
          ).copyWith(fontFeatures: const [FontFeature.tabularFigures()]),
        ),
      ),
    );
  }
}
