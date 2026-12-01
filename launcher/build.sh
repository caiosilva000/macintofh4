#!/bin/bash
# Builds MacintoFH4.app (ad-hoc signed).
set -euo pipefail
HERE="$(cd "$(dirname "$0")" && pwd)"
ROOT="$(cd "$HERE/.." && pwd)"
OUT="$ROOT/build"
APP="$OUT/MacintoFH4.app"

command -v swiftc >/dev/null || { echo "swiftc not found: install Xcode command line tools" >&2; exit 1; }

rm -rf "$APP"
mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources/patches"

swiftc -O -parse-as-library \
  "$HERE"/Sources/*.swift \
  -o "$APP/Contents/MacOS/MacintoFH4" \
  -framework SwiftUI -framework AppKit -framework Network

cp "$HERE/Info.plist" "$APP/Contents/Info.plist"
cp "$HERE/Resources/AppIcon.icns" "$APP/Contents/Resources/AppIcon.icns"
cp "$HERE/Resources/hero.jpg" "$APP/Contents/Resources/hero.jpg"
cp "$ROOT/patches/"*.dll "$APP/Contents/Resources/patches/"

codesign --force --deep --sign - "$APP" >/dev/null 2>&1 || true
echo "built $APP"
