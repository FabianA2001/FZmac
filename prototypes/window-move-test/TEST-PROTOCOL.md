# Test protocol: WindowMoveTest prototype (v0.2)

| Field | Value |
|-------|-------|
| Purpose | Feasibility: list foreign windows via the Accessibility API, read and set position/size |
| Result | **Passed**, confirmed by the product owner ("runs on both laptops", 2026-12-12) |
| macOS version | not documented (private Mac on 2026-12-17: 26.3.1) |
| Mac model / architecture | not documented (both Apple Silicon per spec §5; private Mac: arm64) |
| Tested target app(s) | not documented |
| Successful operations | Window listing, reading geometry, setting position and size (per product owner) |
| Permissions granted | Accessibility (required by the prototype) |
| Signing | ad-hoc (`codesign -s -`) |

Not proven by this prototype: multi-monitor identity, overlay, global drag detection, Spaces,
fullscreen, Stage Manager, permission persistence across updates, MDM behavior (see spec §6.6).
