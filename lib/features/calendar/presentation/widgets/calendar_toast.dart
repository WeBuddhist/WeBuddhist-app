import 'package:flutter/material.dart';

/// The calendar's toast: 358 wide, radius 10, dark fill, 14 white text, with
/// an optional action such as Undo or Try again.
void showCalendarToast(
  ScaffoldMessengerState messenger,
  String message, {
  String? actionLabel,
  VoidCallback? onAction,
  Duration duration = const Duration(seconds: 4),
}) {
  messenger
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        behavior: SnackBarBehavior.floating,
        width: 358,
        duration: duration,
        backgroundColor: const Color(0xFF222222),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        content: Text(
          message,
          style: const TextStyle(fontSize: 14, color: Colors.white),
        ),
        action:
            actionLabel == null || onAction == null
                ? null
                : SnackBarAction(
                  label: actionLabel,
                  textColor: Colors.white,
                  onPressed: onAction,
                ),
      ),
    );
}
