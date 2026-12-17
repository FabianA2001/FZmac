#!/bin/bash
# Builds both apps as signed .app bundles in build/ (ADR-0001, ADR-0006).
# Usage: scripts/build.sh [--skip-tests]
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
BUILD_DIR="$ROOT/build"
VERSION="$(tr -d '[:space:]' < "$ROOT/VERSION")"
BUILD_NUMBER="$(git -C "$ROOT" rev-list --count HEAD 2>/dev/null || echo 1)"
SIGN_IDENTITY_NAME="${FZMAC_SIGN_IDENTITY:-FZmac Local Signing}"
MIN_MACOS="26.0"

command -v swift >/dev/null || { echo "error: swift not found. Install the Xcode Command Line Tools: xcode-select --install" >&2; exit 1; }

cd "$ROOT"
if [[ "${1:-}" != "--skip-tests" ]]; then
  echo "==> Running unit tests"
  swift test
fi

echo "==> Building release (arm64)"
swift build -c release --arch arm64
BIN_DIR="$(swift build -c release --arch arm64 --show-bin-path)"

if security find-identity -v -p codesigning 2>/dev/null | grep -q "\"$SIGN_IDENTITY_NAME\""; then
  SIGN_IDENTITY="$SIGN_IDENTITY_NAME"
  echo "==> Signing with local identity \"$SIGN_IDENTITY\""
else
  SIGN_IDENTITY="-"
  echo "==> WARNING: identity \"$SIGN_IDENTITY_NAME\" not found – using ad-hoc signing."
  echo "    Privacy permissions (Accessibility) may have to be granted again after every rebuild."
  echo "    See INSTALLATION.md → 'Stable signing identity'."
fi

make_app() { # $1 executable, $2 app name, $3 bundle id, $4 LSUIElement (true/false)
  local exe="$1" name="$2" bid="$3" agent="$4"
  local app="$BUILD_DIR/$name.app"
  rm -rf "$app"
  mkdir -p "$app/Contents/MacOS" "$app/Contents/Resources"
  cp "$BIN_DIR/$exe" "$app/Contents/MacOS/$exe"
  cat > "$app/Contents/Info.plist" <<PLIST
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
  <key>CFBundleExecutable</key><string>$exe</string>
  <key>CFBundleIdentifier</key><string>$bid</string>
  <key>CFBundleName</key><string>$name</string>
  <key>CFBundleDisplayName</key><string>$name</string>
  <key>CFBundlePackageType</key><string>APPL</string>
  <key>CFBundleShortVersionString</key><string>$VERSION</string>
  <key>CFBundleVersion</key><string>$BUILD_NUMBER</string>
  <key>LSMinimumSystemVersion</key><string>$MIN_MACOS</string>
  <key>LSUIElement</key><$agent/>
  <key>NSHighResolutionCapable</key><true/>
  <key>NSPrincipalClass</key><string>NSApplication</string>
</dict>
</plist>
PLIST
  codesign --force --sign "$SIGN_IDENTITY" --identifier "$bid" --timestamp=none "$app"
  codesign --verify --strict "$app"
  echo "    built $app"
}

mkdir -p "$BUILD_DIR"
make_app FZWindowManager "FZ Window Manager" local.fzmac.windowmanager true
make_app FZZoneEditor "FZ Zone Editor" local.fzmac.zoneeditor false

echo "==> Done (version $VERSION, build $BUILD_NUMBER, signed with: $SIGN_IDENTITY)"
