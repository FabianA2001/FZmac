#!/bin/bash
# Read-only check whether this Mac can build and run FZmac (spec §6.4). Changes nothing.
set -u
ok()   { echo "  [ok]   $*"; }
warn() { echo "  [warn] $*"; }
fail() { echo "  [fail] $*"; }

echo "FZmac preflight check"
echo "macOS: $(sw_vers -productVersion) ($(sw_vers -buildVersion)), arch: $(uname -m)"
[[ "$(uname -m)" == "arm64" ]] && ok "Apple Silicon" || warn "not arm64 – the release build is arm64 only"
major="$(sw_vers -productVersion | cut -d. -f1)"
(( major >= 26 )) && ok "macOS $major ≥ 26 (deployment target)" || fail "macOS 26 or newer required"

if xcode-select -p >/dev/null 2>&1 && command -v swift >/dev/null; then
  ok "Developer tools: $(xcode-select -p); $(swift --version 2>&1 | head -1)"
else
  fail "Command Line Tools missing – run: xcode-select --install"
fi

echo "Device management:"
enroll="$(profiles status -type enrollment 2>/dev/null || true)"
if echo "$enroll" | grep -qi "MDM enrollment: Yes"; then
  warn "This Mac is MDM-managed. Policies may block self-built apps or the Accessibility permission."
  warn "Do not work around them – ask IT if something is blocked."
else
  ok "No MDM enrollment detected"
fi
echo "$enroll" | sed 's/^/         /'

echo "Gatekeeper: $(spctl --status 2>/dev/null || echo unknown)  (must stay enabled)"
echo "SIP: $(csrutil status 2>/dev/null | head -1)"

if security find-identity -v -p codesigning 2>/dev/null | grep -q "FZmac Local Signing"; then
  ok "Signing identity \"FZmac Local Signing\" present"
else
  warn "No local signing identity – builds will be ad-hoc signed (run scripts/create-signing-identity.sh)"
fi

for app in "FZ Window Manager" "FZ Zone Editor"; do
  p="$HOME/Applications/$app.app"
  if [[ -d "$p" ]]; then
    ok "$app installed ($(defaults read "$p/Contents/Info" CFBundleShortVersionString 2>/dev/null))"
    spctl --assess --type execute "$p" >/dev/null 2>&1 && ok "  Gatekeeper accepts it" \
      || warn "  Gatekeeper assessment: not notarized (expected; locally built apps still run, downloaded copies need 'Open Anyway')"
  else
    warn "$app not installed in ~/Applications"
  fi
done
echo "Accessibility: grant in System Settings → Privacy & Security → Accessibility (checked by the app at launch)."
