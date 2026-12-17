# Acceptance Criteria (Phase 3)

`UT` = automated unit test in `Tests/FZCoreTests` (test name in brackets). `MT` = manual
test in `docs/manual-test-protocol.md`.

| ID | Scenario (Given / When / Then) | Req | Verification |
|----|-------------------------------|-----|--------------|
| AC-01 | Single screen with 3 zones: the cursor in the middle zone at mouse-up → the window gets the middle zone rect. | R-SNAP-4 | UT [SnapSessionTests.snapsIntoZoneUnderCursor], MT-SNAP-1 |
| AC-02 | Two screens with different profiles: each screen shows its own profile's zones. | R-MON-2 | UT [ProfileResolverTests], MT-MULTI-1 |
| AC-03 | Screens are rearranged or the Mac is rebooted: the same monitors keep their profiles (the key does not depend on position or order). | R-MON-1 | UT [MonitorIdentityTests.keyIndependentOfFrameAndOrder], MT-MULTI-3 |
| AC-04 | Several profiles, one of them default: a monitor without an assignment uses the default. | R-MON-2 | UT [ProfileResolverTests.unassignedUsesDefault] |
| AC-05 | An explicit assignment wins over the default. | R-MON-2 | UT [ProfileResolverTests.explicitWins] |
| AC-06 | One profile is assigned to 2 monitors: both use it. | R-MON-2 | UT [ProfileResolverTests.sharedProfile] |
| AC-07 | A configured monitor is disconnected: its assignment stays in the config and is shown as "not connected" in the editor. | R-MON-3 | UT [ProfileResolverTests.disconnectedAssignmentKept], MT-ED-6 |
| AC-08 | A display is added or removed during a drag: the session is cancelled and no snap happens. | R-SNAP-6 | UT [SnapSessionTests.displayChangeCancels], MT-MULTI-4 |
| AC-09 | A window is dragged from screen A to screen B: the overlay switches to B's zones immediately. | R-SNAP-3 | UT [SnapSessionTests.overlayFollowsScreen], MT-MULTI-2 |
| AC-10 | A window is dragged over zones: it is not repositioned until mouse-up. | R-SNAP-4 | UT [SnapSessionTests.noActionBeforeMouseUp], MT-SNAP-2 |
| AC-11 | Overlapping zones in the config and editor are accepted. | R-ZONE-4 | UT [ConfigValidatorTests.overlapAllowed], MT-ED-3 |
| AC-12 | Cursor in 2 overlapping zones: the topmost (last in array) is highlighted and used; "Bring to Front" changes it. | R-ZONE-5 | UT [ZoneHitTesterTests.topmostWins], UT [ZoneEditingTests.zOrder], MT-SNAP-3 |
| AC-13 | Switching Spaces does not change the profile (no per-Space data). | R-MON-4 | by design (schema), MT-SPACE-1 |
| AC-14 | Resolution, scaling or rotation change: zones are recomputed from the new frame; portrait monitors are handled. | R-ED-1 | UT [ZoneGeometryTests.rotatedPortrait], MT-MULTI-5 |
| AC-15 | Adjacent zones without gaps share exact edges after rounding. | R-ZONE-6 | UT [ZoneGeometryTests.adjacentZonesShareEdges] |
| AC-16 | Invalid JSON, invalid values or a newer schemaVersion: rejected with path-qualified errors and the file is untouched; the WM keeps its old config. | R-CFG-2/3/5 | UT [ConfigCodecTests.*], MT-CFG-1 |
| AC-17 | A window that cannot be moved (position not settable) or is fullscreen: no overlay and no change. | R-SNAP-6 | UT [SnapSessionTests.unmovableWindowIgnored], MT-SNAP-5 |
| AC-18 | Suppression modifier held at mouse-up → no snap; held during drag → overlay hidden. | R-SNAP-5 | UT [SnapSessionTests.suppression*], MT-SNAP-4 |
| AC-19 | Window resize (size changes during drag) → no overlay and no snap. | R-SNAP-1 | UT [SnapSessionTests.resizeIsNotAMove] |
| AC-20 | Mouse-up outside any zone → no change. | R-SNAP-6 | UT [SnapSessionTests.noZoneNoSnap] |
| AC-21 | Coordinate conversion is correct for screens left of or above the primary (negative coordinates). | arch | UT [CoordinateSpaceTests] |
| AC-22 | Editor: drawing, moving and resizing stay inside [0,1]; edge snapping works; numeric input works; templates create valid zones. | R-ED-2..5 | UT [ZoneEditingTests, TemplatesTests], MT-ED-1..5 |
| AC-23 | Export from Mac A, import on Mac B: assignments of unknown monitors are shown as not connected and can be re-assigned or removed. | spec 6.5 | MT-ED-7 |
| AC-24 | No animations: overlay show/hide/highlight/screen switch and editor UI are immediate. | R-NF-2 | code review checklist, MT-ANIM-1 |
| AC-25 | Missing Accessibility permission: the WM shows the state and guidance and does not snap; after the grant it starts without a restart. | R-WM-2 | MT-PERM-1 |
| AC-26 | Stage Manager active → no overlay or snap. | R-SNAP-6 | UT [SnapSessionTests.stageManagerIgnored], MT-SNAP-6 |
| AC-F1-1..4 | Zone list and "Add Zone" button | F1 | see `spec/features/F1-zone-list.md` |
| AC-F2-1..8 | Activation circles | F2 | see `spec/features/F2-activation-circle.md` |
| AC-27 | Size not settable → only the position is set. | R-SNAP-7 | UT [SnapSessionTests.sizeNotSettable] |
