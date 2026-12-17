import CoreGraphics
import Foundation

public enum ZoneHitTester {
    /// Radius of an activation circle on screen, in points (F2, R-F2-3).
    public static let activationRadius: CGFloat = 18

    /// Center of a zone's activation circle in CG coords, or nil if the zone has none.
    public static func activationCenter(of zone: Zone, area: CGRect) -> CGPoint? {
        guard let a = zone.activationPoint else { return nil }
        return CGPoint(x: area.minX + CGFloat(a.x) * area.width, y: area.minY + CGFloat(a.y) * area.height)
    }

    /// Zone of the topmost activation circle containing `point` (distance <= radius), or nil (R-F2-4).
    public static func activationZone(at point: CGPoint, profile: Profile, area: CGRect) -> Zone? {
        for zone in profile.zones.reversed() {
            guard let c = activationCenter(of: zone, area: area) else { continue }
            let dx = point.x - c.x, dy = point.y - c.y
            if dx * dx + dy * dy <= activationRadius * activationRadius { return zone }
        }
        return nil
    }

    /// Snap target: an activation circle wins over zone areas; otherwise the topmost zone.
    public static func targetZone(at point: CGPoint, profile: Profile, area: CGRect) -> Zone? {
        activationZone(at: point, profile: profile, area: area) ?? topmostZone(at: point, profile: profile, area: area)
    }

    /// Topmost zone (last in array, D1) whose point rect contains `point` (CG coords, half-open).
    public static func topmostZone(at point: CGPoint, profile: Profile, area: CGRect) -> Zone? {
        for zone in profile.zones.reversed() {
            let r = ZoneGeometry.pointRect(for: zone.rect, in: area)
            if point.x >= r.minX && point.x < r.maxX && point.y >= r.minY && point.y < r.maxY {
                return zone
            }
        }
        return nil
    }

    /// Index of the screen whose frame contains `point` (half-open), or nil.
    public static func screenIndex(at point: CGPoint, screens: [ResolvedDisplay]) -> Int? {
        screens.firstIndex { s in
            let f = s.display.frame
            return point.x >= f.minX && point.x < f.maxX && point.y >= f.minY && point.y < f.maxY
        }
    }
}

/// Facts about the window under the cursor at mouse-down (from Accessibility).
public struct WindowSnapshot: Equatable, Sendable {
    public var origin: CGPoint
    public var size: CGSize
    public var positionSettable: Bool
    public var sizeSettable: Bool
    public var isFullscreen: Bool
    public var isMinimized: Bool

    public init(origin: CGPoint, size: CGSize, positionSettable: Bool = true, sizeSettable: Bool = true,
                isFullscreen: Bool = false, isMinimized: Bool = false) {
        self.origin = origin
        self.size = size
        self.positionSettable = positionSettable
        self.sizeSettable = sizeSettable
        self.isFullscreen = isFullscreen
        self.isMinimized = isMinimized
    }
}

/// Global conditions checked at mouse-down.
public struct SnapConditions: Equatable, Sendable {
    public var snappingEnabled: Bool
    public var stageManagerActive: Bool

    public init(snappingEnabled: Bool = true, stageManagerActive: Bool = false) {
        self.snappingEnabled = snappingEnabled
        self.stageManagerActive = stageManagerActive
    }
}

public enum AbortReason: String, Equatable, Sendable {
    case snappingDisabled = "snapping disabled or no configuration"
    case stageManager = "Stage Manager is active"
    case noWindow = "no window under cursor"
    case fullscreen = "window is fullscreen"
    case minimized = "window is minimized"
    case notMovable = "window position is not settable"
    case resize = "window was resized, not moved"
    case notMoved = "window was not moved"
    case suppressed = "suppression modifier held"
    case noScreen = "cursor is not on a screen"
    case noZone = "no zone under cursor"
    case displayChanged = "display configuration changed"
    case unexpectedEvent = "unexpected event order"
}

public struct OverlayState: Equatable, Sendable {
    /// Screen whose overlay is visible (index into the screens array).
    public let screenIndex: Int
    /// Highlighted zone, if the cursor is in one.
    public let zoneId: String?
}

public enum SnapDecision: Equatable, Sendable {
    /// Set the window to `rect` (CG coords). If `applySize` is false only the origin is set (R-SNAP-7).
    case snap(rect: CGRect, applySize: Bool, zoneId: String)
    case abort(AbortReason)
}

/// Drag state machine (ADR-0003). Value type, no side effects; the platform layer feeds events.
public struct SnapSession: Equatable, Sendable {
    public enum State: Equatable, Sendable {
        case idle
        /// Mouse is down on an eligible window; waiting for it to move.
        case pending(WindowSnapshot)
        /// The window is being moved; the overlay is shown.
        case active(WindowSnapshot)
        /// Not snapping until the next mouse-up.
        case cancelled(AbortReason)
    }

    public private(set) var state: State = .idle
    /// Points of movement before a position change counts as a move (filters AX jitter).
    public static let moveThreshold: CGFloat = 1
    public static let sizeTolerance: CGFloat = 1

    public init() {}

    public var isPending: Bool { if case .pending = state { return true }; return false }
    public var isActive: Bool { if case .active = state { return true }; return false }

    public mutating func mouseDown(window: WindowSnapshot?, conditions: SnapConditions) {
        // A mouse-down while not idle means a mouse-up was lost: start over (no action).
        guard conditions.snappingEnabled else { state = .cancelled(.snappingDisabled); return }
        guard !conditions.stageManagerActive else { state = .cancelled(.stageManager); return }
        guard let w = window else { state = .cancelled(.noWindow); return }
        if w.isFullscreen { state = .cancelled(.fullscreen); return }
        if w.isMinimized { state = .cancelled(.minimized); return }
        if !w.positionSettable { state = .cancelled(.notMovable); return }
        state = .pending(w)
    }

    /// Feed the window's current AX frame while pending.
    public mutating func windowObserved(origin: CGPoint, size: CGSize) {
        guard case .pending(let start) = state else { return }
        if abs(size.width - start.size.width) > Self.sizeTolerance || abs(size.height - start.size.height) > Self.sizeTolerance {
            state = .cancelled(.resize)
            return
        }
        if abs(origin.x - start.origin.x) >= Self.moveThreshold || abs(origin.y - start.origin.y) >= Self.moveThreshold {
            state = .active(start)
        }
    }

    /// External cancellation (display change). Stays cancelled until mouse-up.
    public mutating func cancel(_ reason: AbortReason) {
        if state != .idle { state = .cancelled(reason) }
    }

    /// Overlay to show for the current cursor (CG coords), or nil to hide all overlays.
    public func overlay(cursor: CGPoint, suppressed: Bool, screens: [ResolvedDisplay]) -> OverlayState? {
        guard isActive, !suppressed, let i = ZoneHitTester.screenIndex(at: cursor, screens: screens) else { return nil }
        let s = screens[i]
        let zone = ZoneHitTester.targetZone(at: cursor, profile: s.profile, area: s.display.referenceArea)
        return OverlayState(screenIndex: i, zoneId: zone?.id)
    }

    /// Ends the session and decides. Always returns to idle.
    public mutating func mouseUp(cursor: CGPoint, suppressed: Bool, screens: [ResolvedDisplay]) -> SnapDecision {
        defer { state = .idle }
        switch state {
        case .idle: return .abort(.unexpectedEvent)
        case .cancelled(let r): return .abort(r)
        case .pending: return .abort(.notMoved)
        case .active(let start):
            if suppressed { return .abort(.suppressed) }
            guard let i = ZoneHitTester.screenIndex(at: cursor, screens: screens) else { return .abort(.noScreen) }
            let s = screens[i]
            guard let zone = ZoneHitTester.targetZone(at: cursor, profile: s.profile, area: s.display.referenceArea) else {
                return .abort(.noZone)
            }
            let rect = ZoneGeometry.pointRect(for: zone.rect, in: s.display.referenceArea)
            return .snap(rect: rect, applySize: start.sizeSettable, zoneId: zone.id)
        }
    }
}
