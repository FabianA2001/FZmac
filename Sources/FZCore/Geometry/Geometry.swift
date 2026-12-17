import CoreGraphics
import Foundation

/// Rectangle in normalized coordinates (0...1), origin top-left.
public struct NormRect: Equatable, Sendable {
    public var x: Double
    public var y: Double
    public var width: Double
    public var height: Double

    public init(x: Double, y: Double, width: Double, height: Double) {
        self.x = x
        self.y = y
        self.width = width
        self.height = height
    }

    public var minX: Double { x }
    public var minY: Double { y }
    public var maxX: Double { x + width }
    public var maxY: Double { y + height }

    /// Half-open containment `[min, max)`, so a point belongs to exactly one of two adjacent rects.
    public func contains(_ px: Double, _ py: Double) -> Bool {
        px >= minX && px < maxX && py >= minY && py < maxY
    }

    public static let unit = NormRect(x: 0, y: 0, width: 1, height: 1)
}

/// Conversion between AppKit global coordinates (origin bottom-left of the primary screen,
/// y up) and CG global coordinates (origin top-left of the primary screen, y down).
public enum CoordinateSpace {
    /// - Parameter primaryHeight: height of the screen whose AppKit frame origin is (0,0).
    public static func toCG(_ r: CGRect, primaryHeight: CGFloat) -> CGRect {
        CGRect(x: r.minX, y: primaryHeight - r.maxY, width: r.width, height: r.height)
    }

    public static func toAppKit(_ r: CGRect, primaryHeight: CGFloat) -> CGRect {
        CGRect(x: r.minX, y: primaryHeight - r.maxY, width: r.width, height: r.height)
    }

    public static func toCG(_ p: CGPoint, primaryHeight: CGFloat) -> CGPoint {
        CGPoint(x: p.x, y: primaryHeight - p.y)
    }

    /// Reference area (D20): screen frame minus the top inset (menu bar / notch) but including
    /// the Dock. Inputs and output are AppKit coordinates.
    public static func referenceArea(frame: CGRect, visibleFrame: CGRect) -> CGRect {
        let topInset = max(0, frame.maxY - visibleFrame.maxY)
        return CGRect(x: frame.minX, y: frame.minY, width: frame.width, height: frame.height - topInset)
    }
}

public enum ZoneGeometry {
    /// Converts a normalized rect into points inside `area` (CG coords, top-left origin).
    /// Edges are rounded individually so adjacent zones share edges exactly (R-ZONE-6).
    public static func pointRect(for n: NormRect, in area: CGRect) -> CGRect {
        let left = (area.minX + n.minX * area.width).rounded()
        let right = (area.minX + n.maxX * area.width).rounded()
        let top = (area.minY + n.minY * area.height).rounded()
        let bottom = (area.minY + n.maxY * area.height).rounded()
        return CGRect(x: left, y: top, width: right - left, height: bottom - top)
    }

    /// Normalized position of a point (CG coords) inside `area`. May be outside 0...1.
    public static func normalizedPoint(_ p: CGPoint, in area: CGRect) -> (x: Double, y: Double) {
        guard area.width > 0, area.height > 0 else { return (-1, -1) }
        return (Double((p.x - area.minX) / area.width), Double((p.y - area.minY) / area.height))
    }
}
