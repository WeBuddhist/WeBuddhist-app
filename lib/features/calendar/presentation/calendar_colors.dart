import 'package:flutter/material.dart';

/// Fills and text colors the calendar's cards, tiles and rating chips use.
/// Chip text keeps at least 4.5:1 contrast on its fill in both themes.
class CalendarColors {
  const CalendarColors._(this._dark);

  factory CalendarColors.of(BuildContext context) =>
      CalendarColors._(Theme.of(context).brightness == Brightness.dark);

  final bool _dark;

  /// Date tile of space and personal events, astrology tiles, first-visit card.
  Color get warmFill =>
      _dark ? const Color(0xFF3A2E1F) : const Color(0xFFFDEBD3);

  /// Soul and life-force day tiles.
  Color get goldFill =>
      _dark ? const Color(0xFF3D3214) : const Color(0xFFF8E6B5);

  /// Obstacle day tile.
  Color get roseFill =>
      _dark ? const Color(0xFF4A1F22) : const Color(0xFFF3C8C6);

  Color get goodFill =>
      _dark ? const Color(0xFF16351F) : const Color(0xFFDDF1E1);
  Color get goodText =>
      _dark ? const Color(0xFF8FDEA4) : const Color(0xFF1A6630);

  Color get neutralFill =>
      _dark ? const Color(0xFF3B2E0E) : const Color(0xFFFFF0D2);
  Color get neutralText =>
      _dark ? const Color(0xFFF3CB73) : const Color(0xFF7A4A00);

  Color get badFill =>
      _dark ? const Color(0xFF451B1E) : const Color(0xFFFBE0E0);
  Color get badText =>
      _dark ? const Color(0xFFF5A6A9) : const Color(0xFFA1252B);

  /// The Gu-mig notice's side bar.
  Color get notice => const Color(0xFFF2B33D);

  /// Disabled pill: gray fill, gray text.
  Color get disabledFill =>
      _dark ? const Color(0xFF353535) : const Color(0xFFDADADA);
  Color get disabledText =>
      _dark ? const Color(0xFFA1A1A1) : const Color(0xFF737373);

  /// Card surface: white in light mode.
  Color card(BuildContext context) =>
      _dark ? const Color(0xFF232121) : Colors.white;
}

/// How a rating or status reads: good, neutral or bad.
enum CalendarTone { good, neutral, bad }

extension CalendarToneColors on CalendarTone {
  Color fill(CalendarColors c) => switch (this) {
    CalendarTone.good => c.goodFill,
    CalendarTone.neutral => c.neutralFill,
    CalendarTone.bad => c.badFill,
  };

  Color text(CalendarColors c) => switch (this) {
    CalendarTone.good => c.goodText,
    CalendarTone.neutral => c.neutralText,
    CalendarTone.bad => c.badText,
  };
}
