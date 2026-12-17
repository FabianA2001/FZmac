# Building

## Requirements

- Apple Silicon Mac, macOS 26 or newer (deployment target 26.0, see `spec/decisions/ADR-0005-deployment-target.md`)
- **Xcode Command Line Tools** (`xcode-select --install`). Full Xcode is *not* required.
- Verified with: Apple Swift 6.1.2 (CLT, swift-driver 1.120.5) on macOS 26.3.1 (25D2128), arm64
- No paid Apple Developer membership, no provisioning profiles, no special entitlements

## Commands

| Task | Command |
|------|---------|
| Unit tests (Swift Testing) | `swift test` |
| Debug build | `swift build` |
| Release apps → `build/*.app` (runs the tests first) | `scripts/build.sh` (`--skip-tests` to skip them) |
| Release zip → `dist/` | `scripts/package-release.sh` |
| Install into `~/Applications` | `scripts/install.sh` |
| Check this Mac (read-only) | `scripts/preflight.sh` |
| One-time signing identity | `scripts/create-signing-identity.sh` (run it yourself) |

`scripts/build.sh` uses:
- version = `VERSION` file (`CFBundleShortVersionString`), build number = git commit count;
- signing identity "FZmac Local Signing" if it exists in the keychain, otherwise ad-hoc (`-`).
  Override it with `FZMAC_SIGN_IDENTITY="Name"`.

The architecture is arm64 only, because both target Macs are Apple Silicon (spec §5).

## Developer aids

- `FZMAC_CONFIG_PATH=/path/config.json` overrides the config location for both apps (for testing).
- `"FZ Window Manager.app/Contents/MacOS/FZWindowManager" --diagnose` prints the detected displays, their
  identity keys, frames, rotation and resolved profiles, plus the config and permission status. It
  changes nothing and shows no permission prompt.
- `"FZ Zone Editor.app/Contents/MacOS/FZZoneEditor" --snapshot out.png` renders the editor window into a PNG and quits.
- Logs: `log stream --predicate 'subsystem == "local.fzmac.windowmanager"'`.

## Layout

See `spec/architecture.md`. `FZCore` contains all decision logic and is unit-tested. `FZPlatform` wraps
AppKit, CoreGraphics and Accessibility. The two executable targets are the apps.
