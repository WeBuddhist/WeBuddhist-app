import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_pecha/core/constants/app_assets.dart';

/// The launch screen for members who chose the LBDFI app icon, in place of
/// WeBuddhist's animated one. Taken from the LBDFI app's own splash
/// (WeBuddhist-LBDFI-app, `lib/brand/brand_splash_screen.dart`), so the two
/// apps open the same way.
///
/// The emblem sits still at the centre of a white screen with the
/// organisation's full name under it. Nothing moves. After [holdDuration] it
/// reports [onIntroComplete] and the router moves on.
///
/// Always white, in dark mode too, as the LBDFI app is.
class LbdfiSplashScreen extends StatefulWidget {
  const LbdfiSplashScreen({
    super.key,
    this.playIntro = true,
    this.onIntroComplete,
  });

  /// Hold the screen for [holdDuration]. False reports completion at once,
  /// for the splashes shown after launch (e.g. while a login runs).
  final bool playIntro;

  /// Called once, after the hold or straight away when there is none. Also
  /// fires if the screen goes away first, so a hold on it never sticks.
  final VoidCallback? onIntroComplete;

  static const Duration holdDuration = Duration(seconds: 3);
  static const double logoSize = 152;

  /// LBDFI's name, not translated, as in the LBDFI app.
  static const String fullName =
      'Light of Buddhadharma Foundation International';

  /// Robe Maroon, the LBDFI primary colour.
  static const Color nameColor = Color(0xFF980404);

  @override
  State<LbdfiSplashScreen> createState() => _LbdfiSplashScreenState();
}

class _LbdfiSplashScreenState extends State<LbdfiSplashScreen> {
  static const double _nameGap = 24;
  static const double _horizontalPadding = 32;

  Timer? _hold;
  bool _notified = false;

  /// The app's own brightness, read while the splash is up, so the status
  /// bar can be handed back to it when the splash goes.
  Brightness _appBrightness = Brightness.light;

  @override
  void initState() {
    super.initState();
    if (widget.playIntro) {
      _hold = Timer(LbdfiSplashScreen.holdDuration, _notify);
    } else {
      _notify();
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _appBrightness = Theme.of(context).brightness;
  }

  @override
  void dispose() {
    _hold?.cancel();
    _notify();
    // The splash forces dark status bar icons. Screens without an app bar
    // set none of their own, so hand the app's back, or the dark icons stay
    // on a dark background in dark mode.
    SystemChrome.setSystemUIOverlayStyle(
      _appBrightness == Brightness.dark
          ? SystemUiOverlayStyle.light
          : SystemUiOverlayStyle.dark,
    );
    super.dispose();
  }

  void _notify() {
    if (_notified) return;
    _notified = true;
    final onIntroComplete = widget.onIntroComplete;
    if (onIntroComplete == null) return;
    // May run during a build and the callback changes router state, so run
    // it after the current frame.
    scheduleMicrotask(onIntroComplete);
  }

  @override
  Widget build(BuildContext context) {
    // The platform font, so the name is drawn in the first frame with no
    // font download swapping it afterwards.
    const nameStyle = TextStyle(
      fontSize: 20,
      fontWeight: FontWeight.w700,
      height: 1.3,
      color: LbdfiSplashScreen.nameColor,
      decoration: TextDecoration.none,
    );
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.dark.copyWith(
        statusBarColor: Colors.transparent,
      ),
      child: Scaffold(
        backgroundColor: Colors.white,
        body: LayoutBuilder(
          builder: (context, constraints) {
            final nameTop =
                constraints.maxHeight / 2 +
                LbdfiSplashScreen.logoSize / 2 +
                _nameGap;
            return Stack(
              children: [
                Center(
                  child: Image.asset(
                    AppAssets.lbdfiLogo,
                    width: LbdfiSplashScreen.logoSize,
                    height: LbdfiSplashScreen.logoSize,
                    semanticLabel: 'LBDFI',
                  ),
                ),
                Positioned(
                  top: nameTop,
                  left: _horizontalPadding,
                  right: _horizontalPadding,
                  child: const Text(
                    LbdfiSplashScreen.fullName,
                    textAlign: TextAlign.center,
                    style: nameStyle,
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}
