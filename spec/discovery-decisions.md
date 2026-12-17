# Discovery Decisions (Q&A with the product owner, 2026-12-17)

Supplements `fancyzones_macos_sdd_prompt.md` (spec v7, German, remains the source
document). The answers below are **binding product decisions** for the autonomous
run. They resolve the open questions of spec §5 ("Noch offen") and §12. Do not ask
them again.

## Environment (determined by the agent)

- Development Mac: macOS 26.3.1 (build 25D2128), arm64 (Apple Silicon).
- Only the Xcode Command Line Tools are installed. **No Xcode** (`xcodebuild` is not available).
- Prototype `WindowMoveTest` builds via `swiftc` + `build.sh` with an ad-hoc signature,
  and was confirmed working on both Macs.
- The autonomous run happens on the **private MacBook with multiple monitors** attached.

## Decisions

| # | Topic | Decision |
|---|-------|----------|
| D1 | Overlapping zones (§12.2) | **Editor order wins:** the topmost zone (most recently created, or brought to front in the editor) is selected. The editor needs an explicit z-order ("Bring to Front" / "Send to Back"). The JSON stores the order (array order, documented as such). |
| D2 | Build tooling | **SwiftPM + scripts**, no Xcode project. A core library with tests runs via `swift test`. `build.sh` produces both `.app` bundles and signs them. |
| D3 | Scope of autonomous run | **Full MVP:** write phases 1–4 as spec documents, mark assumptions explicitly, self-approve, then implement the complete MVP including tests. Manual GUI and multi-monitor tests are done by the product owner. The agent prepares test protocols/checklists for them. |
| D4 | Git | **Commit + push** allowed. Make small commits, one per work package. |
| D5 | Monitor without stable ID (§12.1) | **Fallback + manual:** the primary ID is vendor + model + serial number. If the serial is missing or duplicates exist, fall back to the display UUID (`CGDisplayCreateUUIDFromDisplayID`). The Zone Editor shows a notice and allows manual assignment. |
| D6 | Fullscreen & Stage Manager (§12.3) | **Ignore:** for fullscreen windows and while Stage Manager is active, show no overlay and do no snapping. Abort safely and leave the window unchanged. |
| D7 | Overlay style (§12.4) | **Opacity + highlight color optionally configurable in JSON**, with defined defaults. No UI for them, and no animation settings. |
| D8 | Profile assignment (§12.5) | **Zone Editor only.** The Window Manager is a pure menu-bar tool: status, permissions, reload config, pause, quit. |
| D9 | Overlay trigger | The overlay **always appears when a window is dragged** by its title bar. While a **suppression modifier key** is held (default: Shift, **configurable in JSON**), the overlay is hidden and **no snap** happens on mouse-up. |
| D10 | Code signing | The agent writes a **script + guide** for creating a self-signed code-signing certificate. **The product owner creates it.** The agent must NOT create certificates or modify the keychain itself. Until the certificate exists, builds use ad-hoc signing. `build.sh` uses the named identity automatically if it is present. |
| D11 | Device | The autonomous run happens on the private MacBook with multiple monitors. Work MacBook constraints (MDM) remain documented-only. |
| D12 | Language | **Everything in English:** new docs/specs, UI texts, code identifiers and comments. |
| D13 | Editor UI | **A normal window with a scaled monitor preview** and a profile/monitor list beside it. Zones are drawn, moved and resized there. **Monitors may be rotated by 90° or 270° (portrait).** Preview, aspect ratio and coordinate conversion must handle rotation correctly. |
| D14 | Editor aids | **Templates** (starter layouts, e.g. 2 columns, 3 columns), **edge snapping** (to other zones' edges and the screen edges), **numeric input** of X/Y/width/height in percent. **No** grid snapping. |
| D15 | Window Manager launch | **Menu-bar icon only (no Dock icon)**, plus a "Launch at login" option (SMAppService). |
| D16 | Config reload | **Manual** via "Reload Configuration" in the menu-bar menu, with no file watching. If the config is invalid, the previous config stays active and a clear error message is shown. |
| D17 | Rotation vs. profile | **Profiles store an orientation** (landscape/portrait). The editor warns when a profile is assigned to a monitor with a different orientation. Zones are still applied relatively. |
| D18 | Restore size | **No.** Dragging a window out of a zone does not restore its pre-snap size. |
| D19 | Config location | **`~/.config/<app>/config.json`**, shared by editor and WM. Import/export happens via a file dialog in the editor. |
| D20 | Zone reference area | **Screen frame minus the menu bar, but including the Dock area.** The Dock is ignored. This deviates from macOS `visibleFrame`, so compute it as `frame` minus the menu-bar height. |

## Still open / to be decided by the agent (mark as assumptions)

- App names, bundle IDs, `<app>` folder name in `~/.config`.
- How a window drag is detected technically (CGEventTap vs. NSEvent global monitor + AX).
  Document required permissions (Accessibility, possibly Input Monitoring).
- Minimized windows: assumption is to ignore them.
- Behavior when the menu bar auto-hides (affects D20).
