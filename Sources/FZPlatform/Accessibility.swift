import AppKit
import ApplicationServices
import FZCore

/// A window of another app, addressed through the Accessibility API.
public struct AXWindowRef {
    public let element: AXUIElement
    public let pid: pid_t
    public let appName: String
}

/// Accessibility helpers. All functions are synchronous and must run on the main thread.
public enum Accessibility {
    /// Upper bound for a single AX call, so an unresponsive app cannot block the main thread.
    static let messagingTimeout: Float = 0.25

    public static func isTrusted(prompt: Bool) -> Bool {
        let key = kAXTrustedCheckOptionPrompt.takeUnretainedValue() as String
        return AXIsProcessTrustedWithOptions([key: prompt] as CFDictionary)
    }

    public static func openAccessibilitySettings() {
        if let url = URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_Accessibility") {
            NSWorkspace.shared.open(url)
        }
    }

    /// Removes this app's entry from the Accessibility list (`tccutil reset Accessibility <bundle id>`).
    /// Only ever removes a grant, never grants anything. Used when a stale entry from an earlier
    /// (differently signed) build shows the switch as on although the permission does not apply.
    @discardableResult
    public static func resetPermissionEntry(bundleID: String) -> Bool {
        let p = Process()
        p.executableURL = URL(fileURLWithPath: "/usr/bin/tccutil")
        p.arguments = ["reset", "Accessibility", bundleID]
        do {
            try p.run()
            p.waitUntilExit()
            return p.terminationStatus == 0
        } catch {
            return false
        }
    }

    /// Stage Manager state (D6), read from the system's WindowManager preferences.
    public static func isStageManagerActive() -> Bool {
        let v = CFPreferencesCopyAppValue("GloballyEnabled" as CFString, "com.apple.WindowManager" as CFString)
        return (v as? Bool) ?? false
    }

    static func attribute(_ e: AXUIElement, _ name: String) -> CFTypeRef? {
        var v: CFTypeRef?
        return AXUIElementCopyAttributeValue(e, name as CFString, &v) == .success ? v : nil
    }

    static func string(_ e: AXUIElement, _ name: String) -> String? { attribute(e, name) as? String }

    static func bool(_ e: AXUIElement, _ name: String) -> Bool {
        (attribute(e, name) as? NSNumber)?.boolValue ?? false
    }

    static func settable(_ e: AXUIElement, _ name: String) -> Bool {
        var s: DarwinBoolean = false
        return AXUIElementIsAttributeSettable(e, name as CFString, &s) == .success && s.boolValue
    }

    static func axPoint(_ e: AXUIElement, _ name: String) -> CGPoint? {
        guard let v = attribute(e, name), CFGetTypeID(v) == AXValueGetTypeID() else { return nil }
        var out = CGPoint.zero
        return AXValueGetValue(v as! AXValue, .cgPoint, &out) ? out : nil
    }

    static func axSize(_ e: AXUIElement, _ name: String) -> CGSize? {
        guard let v = attribute(e, name), CFGetTypeID(v) == AXValueGetTypeID() else { return nil }
        var out = CGSize.zero
        return AXValueGetValue(v as! AXValue, .cgSize, &out) ? out : nil
    }

    /// The top-level window under a point (CG coords), excluding windows of this process.
    public static func window(at point: CGPoint) -> AXWindowRef? {
        let system = AXUIElementCreateSystemWide()
        AXUIElementSetMessagingTimeout(system, messagingTimeout)
        var hit: AXUIElement?
        guard AXUIElementCopyElementAtPosition(system, Float(point.x), Float(point.y), &hit) == .success,
              let element = hit else { return nil }
        var pid: pid_t = 0
        guard AXUIElementGetPid(element, &pid) == .success, pid != getpid() else { return nil }
        AXUIElementSetMessagingTimeout(element, messagingTimeout)

        var candidate: AXUIElement? = element
        if string(element, kAXRoleAttribute) != (kAXWindowRole as String) {
            if let w = attribute(element, kAXWindowAttribute), CFGetTypeID(w) == AXUIElementGetTypeID() {
                candidate = (w as! AXUIElement)
            } else {
                // Walk up the parent chain (bounded).
                var current = element
                candidate = nil
                for _ in 0..<32 {
                    guard let p = attribute(current, kAXParentAttribute), CFGetTypeID(p) == AXUIElementGetTypeID() else { break }
                    current = p as! AXUIElement
                    if string(current, kAXRoleAttribute) == (kAXWindowRole as String) { candidate = current; break }
                }
            }
        }
        guard let win = candidate, string(win, kAXRoleAttribute) == (kAXWindowRole as String) else { return nil }
        let name = NSRunningApplication(processIdentifier: pid)?.localizedName ?? "pid \(pid)"
        return AXWindowRef(element: win, pid: pid, appName: name)
    }

    public static func frame(of w: AXWindowRef) -> (origin: CGPoint, size: CGSize)? {
        guard let o = axPoint(w.element, kAXPositionAttribute),
              let s = axSize(w.element, kAXSizeAttribute) else { return nil }
        return (o, s)
    }

    public static func snapshot(of w: AXWindowRef) -> WindowSnapshot? {
        guard let f = frame(of: w) else { return nil }
        return WindowSnapshot(origin: f.origin, size: f.size,
                              positionSettable: settable(w.element, kAXPositionAttribute),
                              sizeSettable: settable(w.element, kAXSizeAttribute),
                              isFullscreen: bool(w.element, "AXFullScreen"),
                              isMinimized: bool(w.element, kAXMinimizedAttribute))
    }

    @discardableResult
    static func setPosition(_ w: AXWindowRef, _ p: CGPoint) -> AXError {
        var p = p
        guard let v = AXValueCreate(.cgPoint, &p) else { return .failure }
        return AXUIElementSetAttributeValue(w.element, kAXPositionAttribute as CFString, v)
    }

    @discardableResult
    static func setSize(_ w: AXWindowRef, _ s: CGSize) -> AXError {
        var s = s
        guard let v = AXValueCreate(.cgSize, &s) else { return .failure }
        return AXUIElementSetAttributeValue(w.element, kAXSizeAttribute as CFString, v)
    }

    /// Applies a frame (ADR-0004): position, size, position; then reads back.
    /// Returns a human-readable result for logs and the status menu.
    public static func apply(rect: CGRect, applySize: Bool, to w: AXWindowRef) -> (ok: Bool, message: String) {
        let e1 = setPosition(w, rect.origin)
        guard e1 == .success else { return (false, "setting position failed (AXError \(e1.rawValue))") }
        if applySize {
            setSize(w, rect.size)
            setPosition(w, rect.origin)
        }
        guard let f = frame(of: w) else { return (false, "window disappeared after snapping") }
        let posOK = abs(f.origin.x - rect.minX) <= 1 && abs(f.origin.y - rect.minY) <= 1
        let sizeOK = !applySize || (abs(f.size.width - rect.width) <= 1 && abs(f.size.height - rect.height) <= 1)
        if posOK && sizeOK { return (true, "ok") }
        return (false, "app adjusted frame to \(Int(f.origin.x)),\(Int(f.origin.y)) \(Int(f.size.width))×\(Int(f.size.height))")
    }
}
