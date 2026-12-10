import 'package:flutter/material.dart';

/// Colours of a "Continue with Apple" button, following Apple's guideline:
/// a black button on light backgrounds and a white one on dark backgrounds,
/// so it never sits black on the app's black dark-mode background.
class AppleButtonColors {
  const AppleButtonColors._(this.background, this.foreground);

  factory AppleButtonColors.forBrightness(Brightness brightness) =>
      brightness == Brightness.dark
          ? const AppleButtonColors._(Colors.white, Colors.black)
          : const AppleButtonColors._(Colors.black, Colors.white);

  /// The colours for the theme around [context].
  factory AppleButtonColors.of(BuildContext context) =>
      AppleButtonColors.forBrightness(Theme.of(context).brightness);

  final Color background;

  /// The logo and label colour.
  final Color foreground;
}
