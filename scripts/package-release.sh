#!/bin/bash
# Builds and packages both apps into dist/FZmac-<version>-<build>.zip with a SHA-256 checksum.
set -euo pipefail
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
"$ROOT/scripts/build.sh" "$@"
VERSION="$(tr -d '[:space:]' < "$ROOT/VERSION")"
BUILD_NUMBER="$(git -C "$ROOT" rev-list --count HEAD 2>/dev/null || echo 1)"
NAME="FZmac-$VERSION-$BUILD_NUMBER"
STAGE="$ROOT/dist/$NAME"
rm -rf "$STAGE" "$ROOT/dist/$NAME.zip"
mkdir -p "$STAGE"
ditto "$ROOT/build/FZ Window Manager.app" "$STAGE/FZ Window Manager.app"
ditto "$ROOT/build/FZ Zone Editor.app" "$STAGE/FZ Zone Editor.app"
cp "$ROOT/scripts/install.sh" "$ROOT/INSTALLATION.md" "$STAGE/"
(cd "$ROOT/dist" && ditto -c -k --keepParent "$NAME" "$NAME.zip" && shasum -a 256 "$NAME.zip" > "$NAME.zip.sha256")
rm -rf "$STAGE"
echo "==> Release package: $ROOT/dist/$NAME.zip"
cat "$ROOT/dist/$NAME.zip.sha256"
