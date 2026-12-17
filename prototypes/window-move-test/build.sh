#!/bin/bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
APP_NAME="WindowMoveTest"
BUNDLE_ID="com.local.windowmovetest"
BUILD_DIR="$SCRIPT_DIR/build"
APP_PATH="$BUILD_DIR/$APP_NAME.app"
EXECUTABLE_PATH="$APP_PATH/Contents/MacOS/$APP_NAME"

if ! command -v swiftc >/dev/null 2>&1; then
  echo "Fehler: swiftc wurde nicht gefunden. Installiere die Xcode Command Line Tools mit: xcode-select --install" >&2
  exit 1
fi

rm -rf "$APP_PATH"
mkdir -p "$(dirname "$EXECUTABLE_PATH")"

cat > "$APP_PATH/Contents/Info.plist" <<PLIST
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
    <key>CFBundleExecutable</key>
    <string>$APP_NAME</string>
    <key>CFBundleIdentifier</key>
    <string>$BUNDLE_ID</string>
    <key>CFBundleName</key>
    <string>$APP_NAME</string>
    <key>CFBundlePackageType</key>
    <string>APPL</string>
    <key>CFBundleShortVersionString</key>
    <string>0.2</string>
    <key>CFBundleVersion</key>
    <string>2</string>
    <key>NSHighResolutionCapable</key>
    <true/>
    <key>NSPrincipalClass</key>
    <string>NSApplication</string>
</dict>
</plist>
PLIST

echo "Baue $APP_NAME ..."
swiftc -parse-as-library -swift-version 5 -O \
  "$SCRIPT_DIR/WindowMoveTest.swift" \
  -o "$EXECUTABLE_PATH" \
  -framework AppKit \
  -framework ApplicationServices

# Ad-hoc signing is sufficient for a first local proof-of-concept build.
# For repeated rebuilds, a persistent local signing identity is preferable
# because macOS privacy permissions are tied to code identity.
codesign --force --sign - --identifier "$BUNDLE_ID" "$APP_PATH"

echo
echo "Build erfolgreich:"
echo "  $APP_PATH"
echo
echo "Zum Starten:"
echo "  open \"$APP_PATH\""
