# Decisions Taken Autonomously by the Agent

The product owner asked the agent to work without further questions and to pick the recommended
option wherever a decision was needed. This list records every such decision. Each item can be
changed later; the place to change it is given in brackets.

| # | Topic | Decision | Reason | Where |
|---|-------|----------|--------|-------|
| A1 | macOS deployment target | **macOS 26.0** instead of the "current stable" version | Per Apple's release notes, macOS 27.3 is current (checked 2026-12-17), but the dev Mac runs 26.3.1 and the CLT toolchain targets 26. Targeting 27 would make the app unusable here. | `Package.swift`, `scripts/build.sh` (`MIN_MACOS`), ADR-0005 |
| A2 | App names / bundle IDs | "FZ Window Manager" `local.fzmac.windowmanager`, "FZ Zone Editor" `local.fzmac.zoneeditor` | Neutral, stable, no reverse-DNS domain owned | `scripts/build.sh` |
| A3 | Config folder | `~/.config/fzmac/config.json` | D19 left `<app>` open | `ConfigFile.swift` |
| A4 | Drag detection | NSEvent global mouse monitors + AX window at cursor + "window position changed" confirmation | Needs only Accessibility (no Input Monitoring); excludes resizes and text selection | ADR-0003 |
| A5 | "Title bar" drag | Any drag that *moves* the window counts (also apps with custom drag areas) | More reliable than guessing the title-bar height | `SnapSession.windowObserved` |
| A6 | Size not settable | Move the window to the zone origin, keep its size | Most predictable behavior for fixed-size windows | `SnapSession.mouseUp`, R-SNAP-7 |
| A7 | Min zone size | 2 % of the reference area | Prevents invisible zones | `ZoneEditing.minSize` |
| A8 | Edge-snap distance | 8 view points in the editor | Common default | `ZoneCanvasNSView.snapPoints` |
| A9 | Templates | 2 columns, 3 columns, 2 rows, 2×2 grid, priority 25/50/25 | D14 asked for "templates" without a list | `Templates` |
| A10 | Overlay defaults | zone opacity 0.18, highlight 0.40, color `#3D8BFF`, name labels | Subtle but clearly visible | `OverlayStyle` |
| A11 | Overlay window level | `screenSaver − 1`, joins all Spaces | Must be above normal/floating windows | `OverlayController` |
| A12 | Half-open hit testing | A point on a shared edge belongs to the right/lower zone and screen | Deterministic, no ambiguity | `ZoneHitTester` |
| A13 | Monitor UUID secondary match | An assignment also matches by stored display UUID if its key does not match | Keeps assignments when a serial appears or disappears | `ProfileResolver` |
| A14 | Default profile deletion | The default profile cannot be deleted; deleting another profile removes its monitor assignments (after confirmation) | There must always be exactly one valid default; configs must stay valid | `EditorModel.deleteSelectedProfile` |
| A15 | Missing config in the editor | Start with a "Default" profile (2 columns), write only on Save | No silent file creation | `EditorModel.init` |
| A16 | Unknown JSON keys | Ignored on read, not preserved on write | Simplicity; documented | `configuration-schema.md` |
| A17 | Test framework | Swift Testing (`import Testing`) | XCTest is not available without Xcode | ADR-0001 |
| A18 | Architecture | arm64 only, no universal binary | Both Macs are Apple Silicon (spec §5) | `scripts/build.sh` |
| A19 | Developer aids | `--diagnose` (WM), `--snapshot` (editor), `FZMAC_CONFIG_PATH` override | Testing without touching the real config or needing screen recording | BUILDING.md |
| A20 | Prototype | Moved to `prototypes/window-move-test/` with a test protocol | Spec §6.6 asks to keep it as the technical starting point | |
| A21 | Mouse-up apply timing | Apply the frame on the next main run loop turn after mouse-up | Lets the window server finish the user drag first | `DragController.mouseUp` |
| A22 | Editor UI technology | SwiftUI for the sidebar/inspector, AppKit `NSView` for the canvas, AppKit window/menu | Precise mouse handling; full control over animations | architecture.md |
| A23 | Minimized windows | Ignored (no session) | Spec left it open; safest choice | `SnapSession.mouseDown` |
| A24 | Auto-hidden menu bar | Reference area = full screen height (macOS reports no top inset) | Follows `visibleFrame`; documented | `CoordinateSpace.referenceArea` |

### Features F1/F2 (2026-12-17)

| # | Topic | Decision | Reason | Where |
|---|-------|----------|--------|-------|
| A25 | Zone list placement | Right inspector column, between the profile and zone sections | Left column stays for profiles/monitors | `ZoneList` |
| A26 | Zone list order | Topmost first, with the `#n` z-order number | Like a layer list; matches "who wins" | `ZoneEditing.listRows` |
| A27 | "Add Zone" default rect | x 25 %, y 25 %, 50 % × 50 %, topmost, selected | Visible and easy to adjust | `ZoneEditing.defaultNewZoneRect` |
| A28 | Selected zone drawn on top in the canvas | The outline and handles of the selected zone are drawn above all others | Covered zones selected via the list must be editable | `ZoneCanvasNSView.draw` |
| A29 | Circle radius | Fixed 18 pt (36 pt diameter), not configurable | "Small circle"; minimal scope | `ZoneHitTester.activationRadius` |
| A30 | Circle position | Anywhere in the reference area (also outside its zone), max one per zone | Covered zones need a free spot elsewhere | R-F2-2 |
| A31 | Circle priority | A circle beats zone areas; among circles the topmost zone wins | Deterministic, consistent with D1 | `ZoneHitTester.targetZone` |
| A32 | Schema | Optional `activationPoint`, `schemaVersion` stays 1 | Additive change; both apps ship together | configuration-schema.md |
| A33 | Placement UX | "Place Activation Circle" → crosshair → click; Esc cancels; drag the circle to move it; "Remove" | "Must be placed actively" | `EditorModel.placingActivation` |
| A34 | Circle label | Zone number (`#n`) in the circle, in the overlay and the editor | Connects the circle to its zone | `OverlayView`, canvas |
| A35 | Canvas labels | Moved from center to top-left corner | Nested zones' labels overlapped | `ZoneCanvasNSView.draw` |
| A36 | Dev aid | Editor `--select <zoneId>` (with `--snapshot`); snapshots use the light appearance | Verify the selection rendering without screen recording | `EditorAppDelegate` |

### Fix: stale Accessibility entry after ad-hoc rebuild (2026-12-17)

| # | Topic | Decision | Reason | Where |
|---|-------|----------|--------|-------|
| A37 | Stale TCC entry | "Reset Accessibility Entry…" (menu + start-up alert) runs `tccutil reset Accessibility local.fzmac.windowmanager`, then re-lists the app; the user enables the switch again. `install.sh` does the reset automatically for ad-hoc builds. The menu and `--diagnose` show the signature type | Ad-hoc builds get a new code identity per build; the old entry looks enabled but does not apply. Resetting only removes a grant (no bypass, spec §6.3) | `AppDelegate`, `Accessibility.resetPermissionEntry`, `CodeSignature`, `install.sh` |

## Deviations / limitations found

- **Synthetic end-to-end drag test not executed.** Global drag → overlay → snap needs a real mouse. The
  agent did not post synthetic mouse events on your machine, so as not to interfere with your session.
  It is covered by the manual protocol (`docs/manual-test-protocol.md`, MT-SNAP/MT-MULTI). The state
  machine behind it is unit-tested (AC-01, 08–10, 17–20, 26, 27).
- **Overlay rendering and editor interaction** were verified only by rendering the editor window
  (`--snapshot`) and by `--diagnose` on the real 2-monitor setup (built-in + Acer XF240H rotated
  270°). Both monitors got stable EDID keys.
- **Permission persistence across updates** (spec §6.3) can only be shown after you create the signing
  identity (MT-PERM-3).
- **Open/Save panels** (Import/Export) are system windows; their appearance animation cannot be fully
  disabled (`animationBehavior = .none` is set).
