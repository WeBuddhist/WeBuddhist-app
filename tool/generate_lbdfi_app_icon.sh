#!/usr/bin/env bash
# Builds the LBDFI alternate app icon (issue #1203) for iOS and Android from
# assets/launcher/lbdfi/lbdfi-mark-color.png, the LBDFI mark from the
# WeBuddhist-LBDFI-app brand starter (brand/logo).
#
# flutter_launcher_icons cannot add a second icon without overwriting the
# default one's resources, so this mirrors its output by hand:
#   - iOS: a single-size 1024x1024 icon with no alpha in
#     ios/Runner/Assets.xcassets/LBDFIIcon.appiconset
#   - Android: legacy mipmaps (launcher_icon_lbdfi) and an adaptive icon whose
#     foreground (ic_launcher_foreground_lbdfi) sits on
#     @color/ic_launcher_background_lbdfi, inset 16% like the default icon.
#
# These are placeholders until design delivers a final icon: replace the
# mark (or the two generated 1024 images) and run this again.
#
# Requires ImageMagick 7 (`magick`). Run from the repository root:
#   tool/generate_lbdfi_app_icon.sh
set -euo pipefail

SRC_DIR="assets/launcher/lbdfi"
MARK="$SRC_DIR/lbdfi-mark-color.png"
# Robe Maroon, the LBDFI primary (brand/palette.json). The gold and white
# mark reads on it; it does not on the cream WeBuddhist background.
BACKGROUND="#980404"

FULL="$SRC_DIR/app_icon.png"
FOREGROUND="$SRC_DIR/app_icon_foreground.png"

# Full icon: the mark at 76% on the brand colour, flattened (App Store icons
# must not have an alpha channel).
magick -size 1024x1024 "xc:$BACKGROUND" \
  \( "$MARK" -resize 778x778 \) -gravity center -composite \
  -alpha off -strip "$FULL"

# Adaptive foreground: the mark at 70% on transparent, the same share of the
# canvas as assets/launcher/app_icon_foreground.png.
magick -size 1024x1024 xc:none \
  \( "$MARK" -resize 717x717 \) -gravity center -composite \
  -strip "$FOREGROUND"

# iOS
IOS_SET="ios/Runner/Assets.xcassets/LBDFIIcon.appiconset"
mkdir -p "$IOS_SET"
cp "$FULL" "$IOS_SET/Icon-LBDFI-1024x1024@1x.png"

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

echo "LBDFI app icon generated."
