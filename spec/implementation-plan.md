# Implementation Plan (Phase 4)

Each work package (WP) ends with `swift test` green (where applicable) and one commit.

| WP | Content | Depends | Definition of Done |
|----|---------|---------|--------------------|
| WP0 | Specs (this folder), prototype moved to `prototypes/window-move-test` with test protocol | – | Docs committed |
| WP1 | `Package.swift`, `FZCore` model + ConfigCodec/Validator/Migrator | WP0 | UT for AC-11, AC-16 green |
| WP2 | `FZCore` geometry (CoordinateSpace, ZoneGeometry), MonitorIdentity, ProfileResolver | WP1 | UT AC-02..07, 14, 15, 21 green |
| WP3 | `FZCore` SnapSession + ZoneHitTester | WP2 | UT AC-01, 08..10, 12, 17..20, 26, 27 green |
| WP4 | `FZCore` ZoneEditing + Templates | WP1 | UT AC-12 (z-order), AC-22 green |
| WP5 | `FZPlatform` (DisplayProvider, ConfigFile, Accessibility, NoAnimation) | WP2 | Compiles; `--diagnose` prints displays |
| WP6 | `FZWindowManager` (menu, permission flow, DragMonitor, Overlay, Snapper, launch at login) | WP3, WP5 | Builds; manual protocol MT-SNAP/MULTI prepared |
| WP7 | `FZZoneEditor` (sidebar, canvas, inspector, templates, save/import/export) | WP4, WP5 | Builds; launches; manual protocol MT-ED prepared |
| WP8 | Scripts: build, package-release, install, create-signing-identity, preflight | WP6, WP7 | `scripts/build.sh` produces 2 signed .app + zip |
| WP9 | Docs: README, BUILDING.md, INSTALLATION.md, manual test protocol, agent-decisions | all | Committed and pushed |

| WP10 | F1: zone list + Add Zone (`ZoneEditing.listRows`, `defaultNewZoneRect`, `ZoneList` view) | WP7 | UT AC-F1-1/3 green; MT-F1 prepared |
| WP11 | F2: `Zone.activationPoint`, validation, `ZoneHitTester.targetZone`, overlay circles, editor placement mode | WP3, WP7 | UT AC-F2-1..7 green; MT-F2 prepared |

Out of order changes or deviations are recorded in `spec/agent-decisions.md`.
