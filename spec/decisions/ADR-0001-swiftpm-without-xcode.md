# ADR-0001: SwiftPM + shell scripts instead of an Xcode project

Status: accepted (D2)

**Context.** The dev Mac has only the Command Line Tools installed, and `xcodebuild` is unavailable. The prototype built fine with `swiftc`.
**Decision.** One Swift package with the library targets `FZCore` and `FZPlatform`, two executable targets and a Swift Testing test target. `scripts/build.sh` runs `swift build -c release`, wraps the executables into `.app` bundles (Info.plist, LSUIElement for the WM) and signs them.
**Consequences.** No Interface Builder and no asset catalogs. UI is written in code (SwiftUI/AppKit). Tests use Swift Testing (`import Testing`), which ships with the CLT; XCTest is not available without Xcode.
