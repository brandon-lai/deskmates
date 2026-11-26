#!/usr/bin/env bash
# Builds Deskmates.app and Deskmates.dmg into mac/dist.
#
#   mac/scripts/bundle.sh                universal (arm64 + x86_64)
#   ARCH=native mac/scripts/bundle.sh    this Mac's architecture only, faster
#
# The app is signed ad hoc. Without a Developer ID it can't be notarized, so a
# downloaded copy needs Open Anyway in System Settings > Privacy & Security (or
# `xattr -dr com.apple.quarantine`) the first time. See the README.
set -euo pipefail

VERSION="${VERSION:-0.1.0}"
BUNDLE_ID="app.deskmates.Deskmates"
MAC="$(cd "$(dirname "$0")/.." && pwd)"
ROOT="$(cd "$MAC/.." && pwd)"
DIST="$MAC/dist"
APP="$DIST/Deskmates.app"

cd "$ROOT"
npm run -s scene

cd "$MAC"
if [[ "${ARCH:-universal}" == "native" ]]; then
  FLAGS=(-c release)
else
  FLAGS=(-c release --arch arm64 --arch x86_64)
fi
swift build "${FLAGS[@]}"
BIN="$(swift build "${FLAGS[@]}" --show-bin-path)/Deskmates"

rm -rf "$APP" "$DIST/Deskmates.dmg"
mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources"
cp "$BIN" "$APP/Contents/MacOS/Deskmates"
cp -R "$MAC/Scene" "$APP/Contents/Resources/scene"

WORK="$(mktemp -d)"
"$BIN" --render-icon "$ROOT/brand/icon.svg" "$WORK/Deskmates.iconset"
iconutil -c icns "$WORK/Deskmates.iconset" -o "$APP/Contents/Resources/Deskmates.icns"

cat > "$APP/Contents/Info.plist" <<PLIST
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
  <key>CFBundleName</key><string>Deskmates</string>
  <key>CFBundleDisplayName</key><string>Deskmates</string>
  <key>CFBundleIdentifier</key><string>$BUNDLE_ID</string>
  <key>CFBundleExecutable</key><string>Deskmates</string>
  <key>CFBundleIconFile</key><string>Deskmates</string>
  <key>CFBundlePackageType</key><string>APPL</string>
  <key>CFBundleShortVersionString</key><string>$VERSION</string>
  <key>CFBundleVersion</key><string>$VERSION</string>
  <key>CFBundleInfoDictionaryVersion</key><string>6.0</string>
  <key>LSMinimumSystemVersion</key><string>14.0</string>
  <key>LSUIElement</key><true/>
  <key>LSApplicationCategoryType</key><string>public.app-category.developer-tools</string>
  <key>NSHighResolutionCapable</key><true/>
  <key>NSHumanReadableCopyright</key><string>© 2026 Brandon Lai</string>
</dict>
</plist>
PLIST

codesign --force --deep --sign - --identifier "$BUNDLE_ID" "$APP"
codesign --verify --strict "$APP"

mkdir "$WORK/dmg"
cp -R "$APP" "$WORK/dmg/"
ln -s /Applications "$WORK/dmg/Applications"
hdiutil create -quiet -volname "Deskmates" -srcfolder "$WORK/dmg" -fs HFS+ -format UDZO "$DIST/Deskmates.dmg"
rm -rf "$WORK"

echo "$APP ($(lipo -archs "$APP/Contents/MacOS/Deskmates"))"
echo "$DIST/Deskmates.dmg ($(du -h "$DIST/Deskmates.dmg" | cut -f1))"
