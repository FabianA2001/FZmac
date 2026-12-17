# Architecture (Phase 2)

## Package layout (SwiftPM, D2)

```text
Package.swift
Sources/
  FZCore/            pure Swift, Foundation + CoreGraphics types only (no AppKit, no AX)
    Model/           Config, Profile, Zone, MonitorAssignment, Settings
    Config/          ConfigCodec (load/save/validate/migrate), ConfigValidator, ConfigStore paths
    Geometry/        CoordinateSpace (AppKit <-> CG), ZoneGeometry (normalized <-> points, edge rounding)
    Monitors/        DisplayDescriptor, MonitorIdentity (key derivation), ProfileResolver
    Snapping/        ScreenLayout, ZoneHitTester, SnapSession (drag state machine)
    Editing/         ZoneEditing (create/move/resize/clamp/edge snap), Templates
  FZPlatform/        AppKit/CG/AX adapters shared by both apps
    DisplayProvider  NSScreen + CGDisplay* -> [DisplayDescriptor]
    ConfigFile       file IO in ~/.config/fzmac (atomic write, backup)
    Accessibility    AX helpers: element at point, window attributes, set frame
    NoAnimation      helpers to disable animations
  FZWindowManager/   menu bar app: AppDelegate, StatusMenu, DragMonitor, OverlayController, Snapper
  FZZoneEditor/      SwiftUI app with AppKit canvas: EditorModel, views, ZoneCanvasView
Tests/FZCoreTests/   Swift Testing unit tests (run with `swift test`)
scripts/             build.sh, install.sh, package-release.sh, create-signing-identity.sh, preflight.sh
```

Responsibilities are split so that all decisions (which profile, which zone, which rect,
snap or abort) live in `FZCore` and are unit-tested. The platform layer only gathers facts
(screens, cursor, window attributes) and executes actions (show overlay, set frame).

## Coordinate systems

- **CG global** (top-left of the primary display, y down) is used by AX and by all `FZCore`
  geometry.
- **AppKit global** (bottom-left of the primary display, y up) is used by NSScreen,
  NSEvent.mouseLocation and NSWindow.
- `CoordinateSpace.toCG(rect:primaryHeight:)` / `toAppKit` convert between them:
  `yCG = H − (yAK + h)`. `H` is the height of the screen whose AppKit origin is (0,0).
- Zone normalized coords are in the reference area with a top-left origin. Reference area
  (D20): `frame` minus the top inset `frame.maxY − visibleFrame.maxY` (AppKit). This removes
  the menu bar (and notch area) but not the Dock.
- Rotation (D13): NSScreen frames are already rotated (a portrait monitor reports e.g.
  1080×1920), so normalized zones map correctly. Orientation = `width < height ? portrait : landscape`.

## Monitor identity (D5, ADR-0002)

`DisplayDescriptor { displayID, name, vendorId, modelId, serialNumber, uuid, isBuiltin, frameCG, referenceCG, rotation }`.
`MonitorIdentity.keys(for: [DisplayDescriptor])` returns a key per display: `edid:v:m:s` if
`s != 0` and no other connected display has the same `(v,m,s)`, else `uuid:<UUID>`.
`ProfileResolver.resolve(display, config)`:
1. assignment where `assignment.key == key` → its profile;
2. else an assignment where `assignment.uuid == display.uuid` → its profile;
3. else the default profile. The result records *why* (explicit / uuid / default), for the UI.

## Drag → snap pipeline (ADR-0003)

```text
NSEvent global monitor (leftMouseDown/Dragged/Up, flags on events)
  │ mouseDown(cgPoint)
  ▼
Accessibility.windowAt(point) → WindowRef(AXUIElement, pid, frame, settable flags, fullscreen, minimized)
  │ SnapSession.begin(window?)                   (FZCore)
  ▼ mouseDragged(cgPoint, modifiers)
  if session.pending: read window position (AX) → session.windowMoved(newOrigin, newSize)
       position changed & size unchanged → active ; size changed → cancelled (resize)
  if active: session.update(cursor, suppress) → OverlayState(screenIndex?, highlightedZone?)
       → OverlayController.show(state)  (one borderless window per screen; only the cursor's screen visible)
  ▼ mouseUp(cgPoint, modifiers)
  session.finish(...) → .snap(window, targetRectCG, sizeSettable) | .abort(reason)
  OverlayController.hideAll(); Snapper.apply(...) on the next main run loop turn
```

`SnapSession` is a value-type state machine (`idle → pending → active → idle`, plus
`cancelled`) and is unit-tested with event sequences. Any unexpected event order resets to
`idle` without action.

The overlay window: `NSPanel` borderless, `ignoresMouseEvents`, level `.screenSaver − 1`
(**[A]**: above normal and floating windows), collection behavior
`[.canJoinAllSpaces, .stationary, .fullScreenAuxiliary, .ignoresCycle]`,
`animationBehavior = .none`, `hasShadow = false`. The content view draws in `draw(_:)`
(layer-backed with `NSNull` actions disabled).

## Activation circles (F2)

`ZoneHitTester.targetZone` = `activationZone` (topmost zone whose circle, radius 18 pt around
`area.origin + activationPoint × area.size`, contains the cursor) `??` `topmostZone`. `SnapSession`
uses `targetZone` for both the overlay highlight and the mouse-up decision, so what is highlighted is
always what gets snapped. The overlay draws circles above all zones.

## Editor

SwiftUI `NavigationSplitView`-free layout (an HStack with a sidebar, canvas and inspector, to avoid
system sidebar animations). The canvas is an AppKit `NSView` (`ZoneCanvasView`) via
`NSViewRepresentable` for precise mouse handling. All geometry operations call
`FZCore.ZoneEditing`. The root view applies `.transaction { $0.animation = nil; $0.disablesAnimations = true }`.
Windows get `animationBehavior = .none`. Alerts are `NSAlert` with `animationBehavior = .none`.

## Permissions

Only **Accessibility** is required (AX window control + global mouse monitoring). Input
Monitoring is not required because no keyboard events are monitored: modifier state is read
from `NSEvent.modifierFlags` on mouse events. This is verified manually (MT-PERM-2).

## Space / fullscreen / Stage Manager

No per-Space state exists. The overlay joins all Spaces. Fullscreen windows (`AXFullScreen`)
and active Stage Manager (`com.apple.WindowManager GloballyEnabled`) → no session (D6).
