#!/usr/bin/env bash
# Builds the LBDFI alternate app icon (issue #1203) for iOS and Android.
#
# The two source images are the LBDFI app's own launcher icon, copied from
# the WeBuddhist-LBDFI-app repository (assets/launcher), so both apps show the
# same icon:
#   assets/launcher/lbdfi/app_icon.png             emblem on white, no alpha
#   assets/launcher/lbdfi/app_icon_foreground.png  Android adaptive foreground
#   assets/launcher/lbdfi/splash_logo.png          emblem for the launch screen
#                                                  (assets/images/webuddhist_logo.png
#                                                  in the LBDFI app)
#
# flutter_launcher_icons cannot add a second icon without overwriting the
# default one's resources, so this mirrors its output by hand:
#   - iOS: a single-size 1024x1024 icon in
#     ios/Runner/Assets.xcassets/LBDFIIcon.appiconset
#   - Android: legacy mipmaps (launcher_icon_lbdfi) and an adaptive icon whose
#     foreground (ic_launcher_foreground_lbdfi) sits on
#     @color/ic_launcher_background_lbdfi (white, as in the LBDFI app).
#
# To change the icon, copy new images over those two and run this again.
# Requires ImageMagick 7 (`magick`). Run from the repository root:
#   tool/generate_lbdfi_app_icon.sh
set -euo pipefail

SRC_DIR="assets/launcher/lbdfi"
FULL="$SRC_DIR/app_icon.png"
FOREGROUND="$SRC_DIR/app_icon_foreground.png"
SPLASH="$SRC_DIR/splash_logo.png"

# iOS: App Store icons must not have an alpha channel.
IOS_SET="ios/Runner/Assets.xcassets/LBDFIIcon.appiconset"
mkdir -p "$IOS_SET"
magick "$FULL" -alpha off -strip "$IOS_SET/Icon-LBDFI-1024x1024@1x.png"

# Android
RES="android/app/src/main/res"
for pair in mdpi:48:108 hdpi:72:162 xhdpi:96:216 xxhdpi:144:324 xxxhdpi:192:432; do
  IFS=: read -r density legacy adaptive <<<"$pair"
  mkdir -p "$RES/mipmap-$density" "$RES/drawable-$density"
  magick "$FULL" -resize "${legacy}x${legacy}" -strip \
    "$RES/mipmap-$density/launcher_icon_lbdfi.png"
  magick "$FOREGROUND" -resize "${adaptive}x${adaptive}" -strip \
    "$RES/drawable-$density/ic_launcher_foreground_lbdfi.png"
done

# Launch screen emblem: LbdfiSplashScreen draws it at 152, the Android launch
# background (drawable/launch_background_lbdfi.xml) at its size per density.
magick "$SPLASH" -resize 480x480 -strip assets/images/lbdfi_logo.png
for pair in mdpi:152 hdpi:228 xhdpi:304 xxhdpi:456 xxxhdpi:608; do
  IFS=: read -r density size <<<"$pair"
  magick "$SPLASH" -resize "${size}x${size}" -strip \
    "$RES/drawable-$density/lbdfi_splash_logo.png"
done

echo "LBDFI app icon and launch screen images generated."
