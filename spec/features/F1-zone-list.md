# F1: Zone List and "Add Zone" Button (Zone Editor)

Status: specified 2026-12-17, implemented in the same session.
Request (product owner): "Show all zones of the current preview in a list. Zones can be selected
there. Add a button that creates new zones."

## Requirements

| ID | Requirement |
|----|-------------|
| R-F1-1 | The editor shows a list of **all zones of the profile currently shown in the canvas** (the selected profile). |
| R-F1-2 | Each row shows the zone name (or "Zone" if empty), its z-order position `#n` and its geometry in percent (x, y, width × height). Zones with an activation circle (F2) show a circle icon. |
| R-F1-3 | The list is ordered **topmost first** (last array element first), like a layer list. The `#n` number is the array position + 1, as in the canvas labels. **[A: order]** |
| R-F1-4 | Clicking a row selects that zone; the selection is shared with the canvas and inspector. The selected row is highlighted. Selecting in the canvas highlights the row. |
| R-F1-5 | Selecting a zone through the list works even if the zone is completely covered by other zones in the canvas (its outline is drawn on top while selected). |
| R-F1-6 | An **"Add Zone"** button creates a new zone with a default rect `x 0.25, y 0.25, w 0.5, h 0.5` **[A]**, name "Zone n", appended as topmost, and selects it. |
| R-F1-7 | No animation in the list (no animated selection or insertion; R-NF-2). |
| R-F1-8 | An empty profile shows "No zones – draw one in the preview or click Add Zone". |

## Placement

The list sits in the right inspector column, between the profile section and the zone details
(**[A]**: keeps the left column for profiles and monitors).

## Acceptance criteria

| ID | Scenario | Verification |
|----|----------|--------------|
| AC-F1-1 | A profile with 3 zones shows 3 rows, topmost first | UT [ZoneListTests.orderTopmostFirst], MT-F1-1 |
| AC-F1-2 | Clicking a fully covered zone in the list selects it; the inspector shows it; the canvas draws its outline on top | MT-F1-2 |
| AC-F1-3 | "Add Zone" creates a valid zone (default rect), appended as topmost and selected | UT [ZoneListTests.defaultNewZoneValid], MT-F1-3 |
| AC-F1-4 | Switching the profile or the preview monitor updates the list immediately | MT-F1-4 |
