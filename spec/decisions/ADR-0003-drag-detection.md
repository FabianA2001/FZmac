# ADR-0003: Detecting window drags

Status: accepted

**Options.** (a) a `CGEventTap`: needs a run-loop source and possibly the Input Monitoring permission, and can be disabled by timeouts. (b) `NSEvent.addGlobalMonitorForEvents` for mouse events: read-only and delivered on the main thread; mouse monitoring needs only the Accessibility trust. (c) AX observers (`kAXMovedNotification`) per app: complex, and mouse-up is not observable.
**Decision.** Use (b) for mouse down/dragged/up and read modifiers from the event. Identify the window at mouse-down with `AXUIElementCopyElementAtPosition` and its `AXWindow` ancestor. A session becomes *active* only once that window's AX position differs from its mouse-down position while its size is unchanged. That makes it a real window move, not a text selection or a resize.
**Consequences.** The overlay appears after the first few points of movement, which is no intentional delay. Drags of our own windows are not seen, which is fine. Safe aborts are covered by the state machine in `FZCore.SnapSession`.
