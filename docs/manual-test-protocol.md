# Manual Test Protocol

Fill in one copy per Mac and per release. Result: ✅ pass / ❌ fail (+ note) / ⏭ not tested.
Setup for most tests: install the release, grant Accessibility, and load `config/example-config.json`
via Zone Editor → Import… → Save, then WM → Reload Configuration. Tip: watch the logs with
`log stream --predicate 'subsystem == "local.fzmac.windowmanager"'`, and check "Last:" in the WM menu.

| Field | Value |
|-------|-------|
| Date / tester | |
| Mac (private / work), model | |
| macOS version | |
| FZmac version / build | |
| Signing (ad-hoc / FZmac Local Signing) | |
| Monitors (name, resolution, rotation) | |

## Permissions
| ID | Steps | Expected | Result |
|----|-------|----------|--------|
| MT-PERM-1 | Start the WM without the permission. Grant it in System Settings. | Alert with guidance; menu shows "⚠︎ Accessibility permission missing"; after the grant, "Snapping active" within ~2 s, no restart | |
| MT-PERM-2 | Check System Settings → Privacy & Security → Input Monitoring | The WM is not needed there; snapping works anyway | |
| MT-PERM-3 | Rebuild + reinstall (same signing identity) | Permission still valid (menu "Snapping active"). With ad-hoc: document what happens | |

## Snapping (single screen)
| ID | Steps | Expected | Result |
|----|-------|----------|--------|
| MT-SNAP-1 | Drag a Finder/Safari window by its title bar into zone "Right", release | Overlay appears immediately when the window starts moving; on release the window fills the right half exactly (below the menu bar, Dock area included) | |
| MT-SNAP-2 | Drag slowly across several zones without releasing | Only the highlight changes; the window follows the mouse normally and is not resized during the drag | |
| MT-SNAP-3 | Release inside "Center (overlaps)" where it overlaps "Left"; then in the editor send "Center" to back, save, reload, repeat | First: Center wins (topmost). After send to back: Left wins | |
| MT-SNAP-4 | Hold Shift while dragging; then release with Shift held; also press/release Shift mid-drag | Overlay hidden while Shift is held; no snap when Shift is held at release; overlay returns immediately when Shift is released | |
| MT-SNAP-5 | Drag a fullscreen window / a fixed-size dialog (e.g. System Settings) | Fullscreen: no overlay. Fixed size: snapped to zone origin only (size unchanged), "Last:" mentions it | |
| MT-SNAP-6 | Enable Stage Manager, drag a window | No overlay, no snap. Disable Stage Manager afterwards | |
| MT-SNAP-7 | Resize a window by its edge; select text by dragging; click a title bar without moving | No overlay, no change | |
| MT-SNAP-8 | Release outside every zone (e.g. over the menu bar) | No change | |
| MT-SNAP-9 | WM menu → Pause Snapping, drag a window | No overlay; unpause restores it | |
| MT-SNAP-10 | 50 quick drags in a row between zones | Every release snaps to the highlighted zone; no stuck overlay | |

## Multi-monitor
| ID | Steps | Expected | Result |
|----|-------|----------|--------|
| MT-MULTI-1 | Two monitors with different profiles (e.g. portrait monitor → "Portrait") | Each screen shows its own zones | |
| MT-MULTI-2 | Drag a window from screen A to B without releasing | Overlay switches to B's zones the moment the cursor crosses; A's overlay disappears; no fade | |
| MT-MULTI-3 | Rearrange displays in System Settings → Displays (swap left/right), reboot | Same monitors keep their profiles (`--diagnose` shows the same keys) | |
| MT-MULTI-4 | Unplug a monitor during a drag; release | No snap; the overlay disappears; after replugging it works again | |
| MT-MULTI-5 | Change the resolution/scaling or rotation of a monitor, then drag | Zones match the new geometry; portrait monitor correct | |
| MT-MULTI-6 | Snap into a zone on the other screen than the window started on | Window lands exactly in the zone on the target screen | |

## Spaces
| ID | Steps | Expected | Result |
|----|-------|----------|--------|
| MT-SPACE-1 | Create a second Space on one monitor; drag windows on both Spaces | Same zones on every Space of that monitor | |

## Zone Editor
| ID | Steps | Expected | Result |
|----|-------|----------|--------|
| MT-ED-1 | Draw a zone on empty space; move it; resize it with each handle | Works; stays inside the screen; minimum size 2 % | |
| MT-ED-2 | Move a zone's edge near another zone's edge or the screen edge | It snaps (within ~8 px) | |
| MT-ED-3 | Create overlapping zones; save | Accepted; saved; "Bring to Front"/"Send to Back" changes the top zone | |
| MT-ED-4 | Type X/Y/W/H percentages (also with a comma) | Applied and clamped to stay valid | |
| MT-ED-5 | Apply each template | Valid layout replaces the zones (after confirmation) | |
| MT-ED-6 | Assign a profile to a monitor, disconnect it, reopen the editor | The monitor is listed under "Known Monitors (not connected)" with its profile; it can be removed | |
| MT-ED-7 | Export on Mac A, import on Mac B, save | Unknown monitors are listed as not connected; local monitors fall back to the default or match | |
| MT-ED-8 | Rotated monitor: click "Preview" | The canvas is portrait-shaped; orientation warning when a landscape profile is assigned | |
| MT-ED-9 | Close with unsaved changes | Asks Save / Cancel / Don't Save | |

## F1: Zone list
| ID | Steps | Expected | Result |
|----|-------|----------|--------|
| MT-F1-1 | Select the profile "Laptop" (example config) | List shows 4 zones, topmost first (#4 Center … #1 Left) | |
| MT-F1-2 | Click "Focus (covered…)" in the list | Zone is selected, its outline/handles are drawn on top in the preview, the inspector shows it; it can be resized via handles/percent fields | |
| MT-F1-3 | Click "Add Zone" | New zone 25 %/25 %/50 %×50 % appears, topmost (#n at top of the list), selected | |
| MT-F1-4 | Switch the profile / click "Preview" on another monitor; select a zone in the canvas | List updates immediately; row highlight follows the canvas selection | |

## F2: Activation circle
| ID | Steps | Expected | Result |
|----|-------|----------|--------|
| MT-F2-1 | Example config: drag a window, move the cursor onto circle "3" at the bottom center, release | Circle and zone "Focus" highlight; window snaps into Focus (35 %/30 %, 30 %×40 %) although Center covers it | |
| MT-F2-2 | Editor: select a zone without a circle → nothing drawn. "Place Activation Circle", press Esc → no circle. Place again and click → circle appears. Drag the circle; "Remove" | Behaves as described; Save and reload in the WM shows the change | |
| MT-F2-3 | During a drag, move the cursor in and out of a circle; cross to another screen | Highlight switches instantly, no fade; circles only on the screen whose profile defines them | |
| MT-F2-4 | Release just outside a circle (≈ 20 pt from its center) | The normal topmost zone at that spot is used | |

## Configuration errors
| ID | Steps | Expected | Result |
|----|-------|----------|--------|
| MT-CFG-1 | Break the JSON (e.g. width -1, or `schemaVersion: 2`), then WM → Reload | Alert with path-qualified errors; the previous config stays active; the file is untouched | |
| MT-CFG-2 | Open the editor with the broken file, choose "Start with New Configuration", save | `config.json.broken-<timestamp>` backup exists; new valid file written | |
| MT-CFG-3 | Delete the config file, start the WM | Menu: "No configuration – open the Zone Editor"; no overlay | |

## No animations
| ID | Steps | Expected | Result |
|----|-------|----------|--------|
| MT-ANIM-1 | Watch the overlay appear/disappear/switch screens and highlight; open the editor windows and alerts | All changes are instantaneous; no fade, slide or zoom (except macOS' own open/save panels, which the app cannot fully control) | |
