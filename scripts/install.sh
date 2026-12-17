#!/bin/bash
# Installs both apps into ~/Applications (fixed path keeps privacy permissions stable).
# Usage: install.sh [source-dir]   (default: ./build next to the repo, or the script's folder in a release zip)
set -euo pipefail
HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
SRC="${1:-}"
if [[ -z "$SRC" ]]; then
  if [[ -d "$HERE/FZ Window Manager.app" ]]; then SRC="$HERE"; else SRC="$HERE/../build"; fi
fi
DEST="$HOME/Applications"
mkdir -p "$DEST"

# Quit the running window manager so the bundle can be replaced.
if pgrep -x FZWindowManager >/dev/null; then
  echo "==> Quitting FZ Window Manager"
  osascript -e 'quit app id "local.fzmac.windowmanager"' || true
  sleep 1
fi

for APP in "FZ Window Manager.app" "FZ Zone Editor.app"; do
  [[ -d "$SRC/$APP" ]] || { echo "error: $SRC/$APP not found" >&2; exit 1; }
  rm -rf "$DEST/$APP"
  ditto "$SRC/$APP" "$DEST/$APP"
  echo "==> Installed $DEST/$APP"
  codesign -dv "$DEST/$APP" 2>&1 | grep -E "^(Identifier|Authority|Signature)" | sed 's/^/    /' || true
done

# An ad-hoc signed build has a new code identity every time. The old Accessibility entry then shows the
# switch as on but no longer applies to the new build. Remove only that stale entry (never grants anything).
WM="$DEST/FZ Window Manager.app"
if codesign -dv "$WM" 2>&1 | grep -q "Signature=adhoc"; then
  echo "==> Ad-hoc signed build: removing the stale Accessibility entry of the previous build"
  tccutil reset Accessibility local.fzmac.windowmanager >/dev/null 2>&1 \
    && echo "    Done. Enable 'FZ Window Manager' again in System Settings → Privacy & Security → Accessibility." \
    || echo "    Could not reset; remove the entry with − in System Settings and add it again."
  echo "    Tip: run scripts/create-signing-identity.sh once to avoid this after every update."
fi

echo
echo "Next steps:"
echo "  1. open \"$DEST/FZ Zone Editor.app\"   – create profiles/zones and Save"
echo "  2. open \"$DEST/FZ Window Manager.app\" – grant Accessibility when asked"
echo "If macOS blocks the first launch, see INSTALLATION.md (Gatekeeper)."
