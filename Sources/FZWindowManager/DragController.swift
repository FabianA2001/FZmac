import AppKit
import FZCore
import FZPlatform
import os

/// Connects global mouse events to the `SnapSession` state machine (ADR-0003).
final class DragController {
    private let log = Logger(subsystem: "local.fzmac.windowmanager", category: "drag")
    private var monitors: [Any] = []
    private var session = SnapSession()
    private var window: AXWindowRef?
    let overlay = OverlayController()

    /// Provided by the app delegate.
    var screens: [ResolvedDisplay] = []
    var suppressModifier: SuppressModifier = .shift
    var conditions: () -> SnapConditions = { SnapConditions(snappingEnabled: false) }
    var onResult: (String) -> Void = { _ in }

    var isRunning: Bool { !monitors.isEmpty }

    func start() {
        guard monitors.isEmpty else { return }
        let add: (NSEvent.EventTypeMask, @escaping (NSEvent) -> Void) -> Void = { mask, handler in
            if let m = NSEvent.addGlobalMonitorForEvents(matching: mask, handler: handler) { self.monitors.append(m) }
        }
        add(.leftMouseDown) { [weak self] _ in self?.mouseDown() }
        add(.leftMouseDragged) { [weak self] _ in self?.mouseDragged() }
        add(.leftMouseUp) { [weak self] _ in self?.mouseUp() }
        add(.flagsChanged) { [weak self] _ in self?.refreshOverlay() }
        log.info("drag monitoring started (\(self.monitors.count) monitors)")
    }

    func stop() {
        monitors.forEach { NSEvent.removeMonitor($0) }
        monitors = []
        cancel(.snappingDisabled)
    }

    /// Display configuration changed or config reloaded: never finish a drag on stale data.
    func cancel(_ reason: AbortReason) {
        session.cancel(reason)
        overlay.hideAll()
    }

    private var suppressed: Bool {
        let f = NSEvent.modifierFlags
        switch suppressModifier {
        case .shift: return f.contains(.shift)
        case .control: return f.contains(.control)
        case .option: return f.contains(.option)
        case .command: return f.contains(.command)
        case .none: return false
        }
    }

    private func mouseDown() {
        overlay.hideAll()
        let c = conditions()
        var snapshot: WindowSnapshot?
        window = nil
        if c.snappingEnabled && !c.stageManagerActive, let w = Accessibility.window(at: DisplayProvider.cursorCG()) {
            window = w
            snapshot = Accessibility.snapshot(of: w)
        }
        session.mouseDown(window: snapshot, conditions: c)
    }

    private func mouseDragged() {
        if session.isPending, let w = window {
            if let f = Accessibility.frame(of: w) {
                session.windowObserved(origin: f.origin, size: f.size)
            } else {
                session.cancel(.noWindow)
            }
        }
        refreshOverlay()
    }

    private func refreshOverlay() {
        guard session.isActive else { overlay.hideAll(); return }
        overlay.show(session.overlay(cursor: DisplayProvider.cursorCG(), suppressed: suppressed, screens: screens))
    }

    private func mouseUp() {
        let decision = session.mouseUp(cursor: DisplayProvider.cursorCG(), suppressed: suppressed, screens: screens)
        overlay.hideAll()
        let w = window
        window = nil
        switch decision {
        case .abort(let reason):
            // Plain clicks are not worth reporting.
            if reason != .notMoved && reason != .noWindow && reason != .unexpectedEvent {
                log.info("no snap: \(reason.rawValue, privacy: .public)")
                onResult("No snap: \(reason.rawValue)")
            }
        case .snap(let rect, let applySize, let zoneId):
            guard let w else { onResult("No snap: window lost"); return }
            // Apply on the next run loop turn so the window server has finished the user drag.
            DispatchQueue.main.async { [weak self] in
                let r = Accessibility.apply(rect: rect, applySize: applySize, to: w)
                let zoneName = self?.screens.lazy.flatMap(\.profile.zones).first { $0.id == zoneId }?.name ?? zoneId
                let msg = r.ok ? "Snapped \(w.appName) to \"\(zoneName)\"" : "Snapped \(w.appName) to \"\(zoneName)\" – \(r.message)"
                self?.log.info("\(msg, privacy: .public)")
                self?.onResult(msg)
            }
        }
    }
}
