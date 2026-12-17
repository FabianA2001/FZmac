# ADR-0005: Deployment target macOS 26.0

Status: accepted (agent decision, see agent-decisions.md)

**Context.** Spec §5 asks for "only the current stable macOS". Per Apple's release notes (checked 2026-12-17) the current stable version is macOS 27 "Golden Gate" (27.3). The dev Mac runs macOS 26.3.1 and the CLT Swift 6.1.2 toolchain targets macOS 26.
**Decision.** The deployment target is macOS 26.0, arm64 only. Targeting 27 would make the apps unusable on the current machine. macOS 27 runs 26-targeted apps, so both Macs keep working after an upgrade.
**Consequences.** When both Macs are on 27, the target can be raised (a one-line change in Package.swift).
