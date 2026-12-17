# FZmac – minimal FancyZones for macOS

FZmac snaps windows into user-defined zones, with reliable multi-monitor support and no animations.

- **FZ Zone Editor:** define screen profiles and zones (including overlapping ones), assign physical
  monitors (rotated ones too) to profiles, and pick a global default profile. Import/export as JSON.
- **FZ Window Manager:** menu-bar app. While you drag a window, it shows the zones of the screen under
  the cursor. On release, the window is set to the highlighted zone. Hold **Shift** (configurable) to
  drag without snapping.

## Quick start

```bash
scripts/preflight.sh                  # read-only environment check
scripts/create-signing-identity.sh    # optional, once per Mac: keeps permissions across updates
scripts/build.sh                      # tests + release build → build/
scripts/install.sh                    # → ~/Applications
open ~/Applications/"FZ Zone Editor.app"      # create zones, Save
open ~/Applications/"FZ Window Manager.app"   # grant Accessibility
```

After editing zones, choose **Reload Configuration** in the Window Manager menu.

## Documentation

| Document | Content |
|----------|---------|
| `INSTALLATION.md` | Install, Gatekeeper, permissions, signing, work Mac / MDM, moving configs between Macs |
| `BUILDING.md` | Toolchain, build/test commands, developer aids |
| `spec/` | Spec-driven development: requirements, architecture, configuration schema, acceptance criteria, implementation plan, ADRs |
| `spec/discovery-decisions.md` | Product owner's decisions (D1–D20) |
| `spec/agent-decisions.md` | Decisions the agent took autonomously (A1–A24) and known limitations |
| `docs/manual-test-protocol.md` | Manual acceptance tests |
| `config/example-config.json` | Example configuration |
| `fancyzones_macos_sdd_prompt.md` | Original specification (German) |
| `prototypes/window-move-test/` | First feasibility prototype + test protocol |
