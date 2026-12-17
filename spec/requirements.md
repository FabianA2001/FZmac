# Requirements (Phase 1)

Sources: `fancyzones_macos_sdd_prompt.md` (spec v7, German), `spec/discovery-decisions.md`
(D1–D20), `spec/agent-decisions.md` (decisions the agent took autonomously, marked **[A]**).

Requirement IDs (`R-…`) are referenced by `acceptance-criteria.md` and the tests.

## 1. Glossary

| Term | Definition |
|------|------------|
| **Physical monitor** | A real display device. Identified by a *monitor key* derived from hardware data (see R-MON). Independent of its position, order, resolution, rotation and the active Space. |
| **Monitor key** | `edid:<vendor>:<model>:<serial>` if the serial is non-zero and unique among connected displays, else `uuid:<display UUID>` (D5). |
| **Monitor assignment** | Entry in the config that binds a monitor key to a profile. Kept while the monitor is disconnected. |
| **Profile (screen profile)** | Named, editable set of zones with an orientation (landscape/portrait, D17). Can be assigned to several monitors. |
| **Default profile** | Exactly one profile, chosen globally, used for every monitor without an explicit assignment. |
| **Zone** | Rectangle with ID, name and normalized geometry `x, y, width, height ∈ [0,1]`, origin top-left of the reference area. Zones may overlap; no gaps are inserted. |
| **Reference area** | The monitor's frame minus the menu bar, *including* the Dock area (D20). Normalized coordinates refer to this area. |
| **Z-order** | Order of zones in a profile. The last zone in the array is topmost and wins on overlap (D1). |
| **Snap** | Setting a window's position and size to a zone's rectangle on mouse-up. |
| **Suppression modifier** | Key (default Shift, configurable) that hides the overlay and prevents snapping while held (D9). |

## 2. Products

- **FZ Zone Editor** (`local.fzmac.zoneeditor`): a normal app for editing profiles, zones and monitor assignments.
- **FZ Window Manager** (`local.fzmac.windowmanager`): a menu-bar-only app (no Dock icon) that does the snapping (D15).
- Both share `~/.config/fzmac/config.json` (D19) **[A: folder name]**.

## 3. Functional requirements

### Zones (R-ZONE)
- R-ZONE-1: Any number of zones per profile, each with a unique ID (UUID), a name, normalized geometry and the profile it belongs to.
- R-ZONE-2: Geometry is normalized to the reference area: `0 ≤ x, y`; `width, height > 0`; `x+width ≤ 1`; `y+height ≤ 1` (tolerance 1e-6).
- R-ZONE-3: There is no gap/spacing property. Zones are applied exactly as defined.
- R-ZONE-4: Overlaps are allowed and never rejected by validation.
- R-ZONE-5: Z-order is the array order; the editor offers "Bring to Front" / "Send to Back" (D1).
- R-ZONE-6: Edge rounding: pixel rects are computed from rounded *edges*, so adjacent zones share an edge exactly (no gap and no overlap).

### Editor (R-ED)
- R-ED-1: The window shows a scaled preview of the selected monitor (correct aspect ratio, including 90°/270° rotation) or, without a monitor, of the profile orientation (D13).
- R-ED-2: Draw a zone by dragging on empty space. Move a zone by dragging it, resize it with edge/corner handles, and select it with a click.
- R-ED-3: Edge snapping to other zones' edges and to the reference area edges (threshold 8 view points) (D14). No grid.
- R-ED-4: Numeric input of X/Y/W/H in percent for the selected zone (D14).
- R-ED-5: Templates: 2 columns, 3 columns, 2 rows, 2×2 grid, priority (25/50/25) (D14) **[A: set]**.
- R-ED-6: Profiles: create, rename, delete (not the default profile), set as default, set orientation.
- R-ED-7: Monitors: list connected and known monitors, assign a profile or "Default", show warnings for fallback IDs (D5), orientation mismatch (D17) and disconnected monitors. Remove a stale assignment.
- R-ED-8: Save (atomic), revert, import and export JSON via file dialogs (spec §6.1.5).
- R-ED-9: A broken config file is never overwritten silently. The editor shows the error and offers to start fresh; the broken file is first backed up to `config.json.broken-<timestamp>`.

### Monitors and profiles (R-MON)
- R-MON-1: Monitors are identified by monitor key (glossary). Display order, position and name are not used for identity.
- R-MON-2: Resolution: an explicit assignment matched by key, or else by stored display UUID, gives that profile. Otherwise the default profile is used.
- R-MON-3: Assignments persist while a monitor is disconnected.
- R-MON-4: All Spaces of a monitor use the same profile (no per-Space data exists).
- R-MON-5: A monitor whose identity is only UUID-based is flagged in the editor (D5).

### Snapping (R-SNAP)
- R-SNAP-1: When the user starts dragging a window (the window's position actually changes while its size stays the same), an overlay of the zones of the screen under the cursor appears immediately (D9).
- R-SNAP-2: The zone under the cursor (topmost by z-order) is highlighted; zones are drawn semi-transparently with configurable opacity/color (D7).
- R-SNAP-3: When the cursor crosses to another screen, the overlay switches to that screen's zones immediately.
- R-SNAP-4: The window is not moved during the drag. On mouse-up over a zone it is set to the zone rect.
- R-SNAP-5: While the suppression modifier is held the overlay is hidden; if it is held at mouse-up, no snap happens.
- R-SNAP-6: Safe abort (no change to the window) when the window cannot be determined, is fullscreen, is minimized, has a non-settable position, the cursor is on no screen or no zone, Stage Manager is active (D6), the display configuration changes during the drag, snapping is paused, or the config is not loaded.
- R-SNAP-7: If the size is not settable, only the position is set (to the zone origin) **[A]**. If the app refuses the requested size, the result is logged; there is no retry loop.
- R-SNAP-8: No restore of the pre-snap size (D18).

### Configuration (R-CFG)
- R-CFG-1: JSON with `schemaVersion` (currently 1). See `configuration-schema.md`.
- R-CFG-2: Validation on load with clear, path-qualified error messages (e.g. `profiles[1].zones[0].width: must be > 0`).
- R-CFG-3: An unsupported newer version is rejected ("created by a newer version"). Older versions are migrated in memory (registry of migrations; none exist yet).
- R-CFG-4: Defaults for optional settings (overlay style, suppression key).
- R-CFG-5: The Window Manager reloads only on "Reload Configuration" (D16). If the new file is invalid, the old config stays active and the error is shown.

### Window Manager app (R-WM)
- R-WM-1: Menu-bar item only. The menu shows status (permission, config, monitors → profile), Pause Snapping, Reload Configuration, Open Zone Editor, Open Accessibility Settings, Launch at Login, Quit.
- R-WM-2: Checks the Accessibility permission on start and keeps checking every 2 s until it is granted. Guides the user (alert + settings link) and never automates the grant.
- R-WM-3: `--diagnose` CLI flag prints the detected displays, keys and resolved profiles, then exits (no permission prompt) **[A]**.

### Feature extensions
- **F1 Zone list + "Add Zone" button** (Zone Editor): `spec/features/F1-zone-list.md` (R-F1-1..8).
- **F2 Activation circle** (optional per zone; reaches zones covered by others): `spec/features/F2-activation-circle.md` (R-F2-1..11). It changes R-ZONE-5/R-SNAP-2: an activation circle under the cursor takes priority over the topmost-zone rule.

## 4. Non-functional

- R-NF-1 Reliability first; never guess (spec §1.1).
- R-NF-2 **No animations** anywhere (window `animationBehavior = .none`, SwiftUI transactions without animation, no Core Animation implicit actions, overlay drawn via `draw(_:)`).
- R-NF-3 Core logic (`FZCore`) has no AppKit dependency and is unit-tested.
- R-NF-4 No network, no telemetry; everything local.
- R-NF-5 Deployment target macOS 26.0, arm64 **[A, see agent-decisions]**.
- R-NF-6 Build without Xcode or a paid membership (SwiftPM + scripts, D2).

## 5. MVP scope & non-goals

In scope: spec §10 table. Non-goals: auto-snapping without overlay, keyboard shortcuts,
per-Space layouts, cloud sync, telemetry, restore size, grid snapping, file watching, Stage
Manager or fullscreen support, minimized windows.

## 6. Technical risks

| Risk | Mitigation |
|------|-----------|
| Global drag detection across apps | NSEvent global monitor (mouse down/dragged/up) + AX window identification + position-change confirmation (ADR-0003). |
| Window under cursor misidentified | `AXUIElementCopyElementAtPosition`, then the `AXWindow` ancestor; confirm by the window's position changing. Otherwise do nothing. |
| Mouse-up lost | A mouse-down without a matching session resets the state; a display change cancels the session; a 2 s AX messaging timeout. |
| Coordinate systems (AppKit bottom-left vs CG top-left) | One pure conversion function, unit-tested with negative and rotated layouts. |
| Permission loss on update with ad-hoc signing | Stable self-signed identity (script + guide, D10). |
| Cross-monitor resize clamps | Set position → size → position (ADR-0004). |
