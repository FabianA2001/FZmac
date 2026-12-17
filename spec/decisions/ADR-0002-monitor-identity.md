# ADR-0002: Monitor identity key

Status: accepted (D5)

**Options.** (a) the display ID: changes across reboots and ports, so it is rejected. (b) the display UUID (`CGDisplayCreateUUIDFromDisplayID`): stable for most displays, but may change with the port or OS. (c) EDID vendor/model/serial: stable across ports, but the serial is often 0 and twins can collide.
**Decision.** Use the key `edid:v:m:s` when the serial is non-zero and unique among connected displays; otherwise use `uuid:<UUID>`. Assignments also store the UUID as a secondary match. The editor flags UUID-only monitors and lets the user re-assign them manually (a stale entry can be removed).
**Consequences.** Two identical monitors without serials are distinguished by UUID only. If the UUID changes, the monitor falls back to the default profile (safe and visible in the editor), never to the wrong profile.
