# F2: Activation Circle for Zones

Status: specified 2026-12-17, implemented in the same session.
Request (product owner): "For certain zones, a small circle can be placed on the screen that activates
this zone. It is meant for reaching zones that are completely covered by other zones. The circle must
be placed actively."

## Concept

A zone can optionally have **one activation circle**: a point in the profile's normalized reference
area. During a window drag, the overlay draws the circle. If the cursor is inside a circle, that
circle's zone becomes the target, regardless of the zones covering that spot. On mouse-up, the window
is snapped into **the zone** (not into the circle).

## Requirements

| ID | Requirement |
|----|-------------|
| R-F2-1 | Zones have no circle by default. A circle exists only after the user explicitly places it in the editor ("must be placed actively"). |
| R-F2-2 | At most one circle per zone. Its position is stored as normalized point `activationPoint: {x, y}` with `0 ≤ x, y ≤ 1` in the reference area of the profile. The circle may lie anywhere in the area, including outside its zone. |
| R-F2-3 | The circle has a fixed radius of **18 points** on screen (a diameter of 36 pt) **[A]**. It is not configurable (minimal scope). |
| R-F2-4 | **Hit priority:** if the cursor is inside (distance ≤ radius) one or more circles, the target is the zone of the topmost hit circle (by zone z-order, D1). Otherwise the normal topmost-zone rule applies. |
| R-F2-5 | The overlay draws all circles of the screen's profile above the zones: a semi-transparent filled circle with an outline in the overlay color. The circle of the targeted zone and the zone itself are highlighted. The circle is labelled with the zone's number or initial. **[A]** |
| R-F2-6 | Circles count only inside the screen they belong to (each screen uses its own profile). The parts of a circle beyond the screen edge are ignored (half-open screen frame). |
| R-F2-7 | Editor: for the selected zone the inspector offers **"Place Activation Circle"**. After clicking it, the next click into the canvas places the circle (crosshair cursor, hint text; Esc or clicking the button again cancels). If a circle exists: **"Move Activation Circle"** (same flow) and **"Remove Activation Circle"**. A circle can also be dragged directly in the canvas. |
| R-F2-8 | The canvas draws circles scaled to the preview monitor (radius = 18 pt × canvas scale). The selected zone's circle is connected to its zone by a dashed line. |
| R-F2-9 | Validation: `activationPoint.x/y` must be finite and within [0,1] (path-qualified error). |
| R-F2-10 | No animations (R-NF-2). |
| R-F2-11 | Templates and new zones have no circle. Duplicating a profile copies the circles. |

## Schema change

```json
{ "id": "…", "name": "Center", "x": 0.2, "y": 0.1, "width": 0.6, "height": 0.8,
  "activationPoint": { "x": 0.5, "y": 0.05 } }
```

`activationPoint` is **optional** and additive, so `schemaVersion` stays **1** **[A]**. Older builds
ignore the key when reading, but an older *editor* would drop it on save. Update both apps together
(they are always released as one package).

## Acceptance criteria

| ID | Scenario | Verification |
|----|----------|--------------|
| AC-F2-1 | A zone covered completely by a larger topmost zone is reachable: cursor in its circle → target is the covered zone; mouse-up snaps it into the covered zone's rect | UT [ActivationCircleTests.circleBeatsCoveringZone], MT-F2-1 |
| AC-F2-2 | Cursor outside every circle → the normal topmost rule applies | UT [ActivationCircleTests.outsideCircleNormalRule] |
| AC-F2-3 | Two overlapping circles → the circle of the topmost zone wins | UT [ActivationCircleTests.overlappingCirclesTopmostWins] |
| AC-F2-4 | Boundary: distance = radius hits, radius + 0.5 misses | UT [ActivationCircleTests.radiusBoundary] |
| AC-F2-5 | A circle in an area where no zone exists (e.g. the zone lies elsewhere) still activates its zone | UT [ActivationCircleTests.circleOutsideItsZone] |
| AC-F2-6 | Invalid activation points are rejected with a path-qualified error; missing points are valid | UT [ConfigCodecTests.activationPoint*] |
| AC-F2-7 | Editor: no circle appears until "Place Activation Circle" + a canvas click; remove and move work; Esc cancels placement | UT [ZoneEditingTests.placeActivationPoint], MT-F2-2 |
| AC-F2-8 | The overlay shows circles immediately, without animation, and highlights circle + zone when hovered | MT-F2-3 |
