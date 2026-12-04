#!/usr/bin/env bash
# photo_manager (3.10.0 up to at least 3.12.0) says it supports iOS 9, which
# Xcode 26 raises to 12, but depends on FlutterFramework, which needs 13, so
# the archive stops with "The package product 'FlutterFramework' requires
# minimum platform version 13.0". The app itself needs 15. Raise the package's
# minimum to match. Run after `flutter pub get`; safe to run again.
# Remove once photo_manager declares iOS 13 or higher itself.
set -euo pipefail

root="$(python3 - <<'PY'
import json, urllib.parse
packages = json.load(open('.dart_tool/package_config.json'))['packages']
uri = next(p['rootUri'] for p in packages if p['name'] == 'photo_manager')
print(urllib.parse.unquote(urllib.parse.urlparse(uri).path))
PY
)"

found=0
for manifest in "$root"/{darwin,ios}/photo_manager/Package.swift; do
  [ -f "$manifest" ] || continue
  found=1
  perl -i -pe 's/\.iOS\("(?:9|1[0-2])\.0"\)/.iOS("15.0")/' "$manifest"
  echo "$manifest: $(grep -o '\.iOS([^)]*)' "$manifest")"
done

if [ "$found" = 0 ]; then
  echo "::error::No photo_manager Package.swift under $root"
  exit 1
fi
