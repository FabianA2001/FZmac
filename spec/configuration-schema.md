# Configuration Schema (v1)

File: `~/.config/fzmac/config.json` (UTF-8, pretty-printed with sorted keys, written atomically).
Shared by the Zone Editor (read/write) and the Window Manager (read-only).

## Structure

```json
{
  "schemaVersion": 1,
  "settings": {
    "defaultProfileId": "6F1C…",
    "suppressModifier": "shift",
    "overlay": {
      "zoneOpacity": 0.18,
      "highlightOpacity": 0.40,
      "color": "#3D8BFF"
    }
  },
  "profiles": [
    {
      "id": "6F1C…",
      "name": "Default",
      "orientation": "landscape",
      "zones": [
        { "id": "A1…", "name": "Left",  "x": 0.0, "y": 0.0, "width": 0.5, "height": 1.0 },
        { "id": "B2…", "name": "Right", "x": 0.5, "y": 0.0, "width": 0.5, "height": 1.0 }
      ]
    }
  ],
  "monitors": [
    {
      "key": "edid:1552:41001:16843009",
      "displayName": "DELL U2720Q",
      "vendorId": 1552, "modelId": 41001, "serialNumber": 16843009,
      "uuid": "37D8832A-2D66-02CA-B9F7-8F30A301B230",
      "profileId": "6F1C…"
    }
  ]
}
```

## Fields

| Path | Type | Required | Rules / default |
|------|------|----------|-----------------|
| `schemaVersion` | int | yes | `1`. `> 1` → error "newer version". `< 1` → error (no older versions exist). |
| `settings.defaultProfileId` | string | yes | Must reference an existing profile. |
| `settings.suppressModifier` | string | no | `shift` (default), `control`, `option`, `command`, `none`. |
| `settings.overlay.zoneOpacity` | number | no | 0…1, default 0.18. |
| `settings.overlay.highlightOpacity` | number | no | 0…1, default 0.40. |
| `settings.overlay.color` | string | no | `#RRGGBB`, default `#3D8BFF`. |
| `profiles` | array | yes | At least one entry. IDs unique. Names non-empty. |
| `profiles[].orientation` | string | no | `landscape` (default) or `portrait`. Informational; used for warnings (D17). |
| `profiles[].zones` | array | yes | May be empty. **Array order = z-order, last = topmost.** |
| `zones[].id` | string | yes | Unique within the whole file. |
| `zones[].name` | string | no | Default `""`. |
| `zones[].x,y,width,height` | number | yes | Finite. `x,y ≥ 0`, `width,height > 0`, `x+width ≤ 1`, `y+height ≤ 1` (ε = 1e-6). Origin is the top-left of the reference area. |
| `zones[].activationPoint` | object | no | F2. `{ "x": n, "y": n }`, both finite and within 0…1 (normalized in the reference area, origin top-left). Absent = no activation circle. Additive field, `schemaVersion` stays 1. |
| `monitors` | array | no | Default `[]`. Keys unique. |
| `monitors[].key` | string | yes | `edid:<vendor>:<model>:<serial>` or `uuid:<UUID>`. |
| `monitors[].profileId` | string | yes | Must reference an existing profile. |
| `monitors[].displayName`, `vendorId`, `modelId`, `serialNumber`, `uuid` | | no | Informational and secondary matching (`uuid`). |

There is intentionally **no** gap/spacing field, **no** animation setting and **no** per-Space data.
Unknown keys are ignored on read. The editor does not preserve them on write (documented
limitation).

## Validation

The validator collects **all** errors as `path: message` strings. One or more errors mean the
config is rejected:
- WM: keeps the previous config (or "no config") and shows the first errors in the menu and an alert.
- Editor: shows the errors. It never overwrites the file without first making a backup
  (`config.json.broken-YYYYMMDD-HHMMSS`).

## Migration

`ConfigMigrator` holds an ordered list of `(fromVersion, transform)` working on the raw JSON
dictionary. It runs before decoding. Version 1 has no migrations. A future v2 adds `1 → 2`.
The original file is backed up (`config.json.v1-backup`) before the editor writes a migrated
file.

## Missing file

- WM: state "No configuration". Snapping is disabled and the menu points to the Zone Editor.
- Editor: starts with a built-in default config (profile "Default", 2 columns, landscape). It is
  written only on Save.
