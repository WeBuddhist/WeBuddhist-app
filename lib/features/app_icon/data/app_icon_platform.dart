import 'package:flutter/foundation.dart';
import 'package:flutter_dynamic_icon_plus/flutter_dynamic_icon_plus.dart';
import 'package:flutter_pecha/core/utils/app_logger.dart';
import 'package:flutter_pecha/features/app_icon/domain/app_icon.dart';

/// Changes the home-screen icon.
///
/// iOS changes it at once and shows its own "You have changed the icon"
/// alert, so [apply] is only ever called from something the member tapped
/// (App Review Guideline 4.6). Android swaps the launcher activity-alias once
/// the app leaves the foreground, because swapping it while in use can close
/// the app on some launchers.
abstract class AppIconPlatform {
  /// Whether this device can show icons other than the primary one.
  Future<bool> get isSupported;

  /// Whether a change only shows after the member leaves the app (Android).
  bool get appliesInBackground;

  /// The icon the device shows now, or null if it cannot tell.
  Future<AppIcon?> current();

  /// Asks the device to show [icon]. False if it refused.
  Future<bool> apply(AppIcon icon);
}

class FlutterDynamicIconPlatform implements AppIconPlatform {
  FlutterDynamicIconPlatform();

  static final _logger = AppLogger('AppIconPlatform');

  bool get _isIOS => !kIsWeb && defaultTargetPlatform == TargetPlatform.iOS;

  bool get _isAndroid =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

  @override
  bool get appliesInBackground => _isAndroid;

  @override
  Future<bool> get isSupported async {
    if (!_isIOS && !_isAndroid) return false;
    try {
      return await FlutterDynamicIconPlus.supportsAlternateIcons;
    } catch (e, st) {
      _logger.warning('supportsAlternateIcons failed', e, st);
      return false;
    }
  }

  @override
  Future<AppIcon?> current() async {
    if (!_isIOS && !_isAndroid) return null;
    try {
      final name = await FlutterDynamicIconPlus.alternateIconName;
      return AppIcon.fromPlatformName(name, isIOS: _isIOS);
    } catch (e, st) {
      _logger.warning('alternateIconName failed', e, st);
      return null;
    }
  }

  @override
  Future<bool> apply(AppIcon icon) async {
    if (!_isIOS && !_isAndroid) return false;
    try {
      await FlutterDynamicIconPlus.setAlternateIconName(
        // Android always gets an alias name: the plugin reads null as "the
        // .DEFAULT alias", which this app does not have, and would then
        // disable every launcher entry.
        iconName: _isIOS ? icon.iosIconName : icon.androidAliasName,
      );
      _logger.info('App icon set to ${icon.storageValue}');
      return true;
    } catch (e, st) {
      _logger.error('Could not set app icon ${icon.storageValue}', e, st);
      return false;
    }
  }
}
