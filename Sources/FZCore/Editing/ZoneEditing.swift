import Foundation

/// Pure editing operations in normalized space, used by the Zone Editor canvas (R-ED-2..5).
public enum ZoneEditing {
    /// Smallest allowed zone edge (2 % of the reference area) **[A]**.
    public static let minSize = 0.02

    public struct Edges: OptionSet, Hashable, Sendable {
        public let rawValue: Int
        public init(rawValue: Int) { self.rawValue = rawValue }
        public static let left = Edges(rawValue: 1)
        public static let right = Edges(rawValue: 2)
        public static let top = Edges(rawValue: 4)
        public static let bottom = Edges(rawValue: 8)
    }

    static func clamp01(_ v: Double) -> Double { min(1, max(0, v)) }

    /// Rectangle spanned by two points, clamped to the unit square.
    public static func rect(from a: (x: Double, y: Double), to b: (x: Double, y: Double)) -> NormRect {
        let x0 = clamp01(min(a.x, b.x)), x1 = clamp01(max(a.x, b.x))
        let y0 = clamp01(min(a.y, b.y)), y1 = clamp01(max(a.y, b.y))
        return NormRect(x: x0, y: y0, width: x1 - x0, height: y1 - y0)
    }

    /// Moves a rect by a delta, keeping its size and staying inside the unit square.
    public static func move(_ r: NormRect, dx: Double, dy: Double) -> NormRect {
        NormRect(x: min(max(0, r.x + dx), 1 - r.width), y: min(max(0, r.y + dy), 1 - r.height),
                 width: r.width, height: r.height)
    }

    /// Moves the given edges to the point, enforcing the minimum size and the unit square.
    public static func resize(_ r: NormRect, edges: Edges, to p: (x: Double, y: Double)) -> NormRect {
        var minX = r.minX, maxX = r.maxX, minY = r.minY, maxY = r.maxY
        if edges.contains(.left) { minX = min(max(0, p.x), maxX - minSize) }
        if edges.contains(.right) { maxX = max(min(1, p.x), minX + minSize) }
        if edges.contains(.top) { minY = min(max(0, p.y), maxY - minSize) }
        if edges.contains(.bottom) { maxY = max(min(1, p.y), minY + minSize) }
        return NormRect(x: minX, y: minY, width: maxX - minX, height: maxY - minY)
    }

    /// Candidate snap lines: screen edges plus the edges of `others` (D14).
    public static func snapLines(others: [NormRect]) -> (xs: [Double], ys: [Double]) {
        var xs: [Double] = [0, 1], ys: [Double] = [0, 1]
        for o in others { xs += [o.minX, o.maxX]; ys += [o.minY, o.maxY] }
        return (xs, ys)
    }

    static func nearest(_ v: Double, in lines: [Double], threshold: Double) -> Double? {
        var best: Double?
        for l in lines where abs(l - v) <= threshold {
            if best == nil || abs(l - v) < abs(best! - v) { best = l }
        }
        return best
    }

    /// Snaps a moved rect: whichever of its edges is closest to a line shifts the rect onto it.
    public static func snapMoved(_ r: NormRect, others: [NormRect], thresholdX: Double, thresholdY: Double) -> NormRect {
        let lines = snapLines(others: others)
        var out = r
        let lx = nearest(r.minX, in: lines.xs, threshold: thresholdX).map { $0 - r.minX }
        let rx = nearest(r.maxX, in: lines.xs, threshold: thresholdX).map { $0 - r.maxX }
        if let d = [lx, rx].compactMap({ $0 }).min(by: { abs($0) < abs($1) }) { out.x += d }
        let ty = nearest(r.minY, in: lines.ys, threshold: thresholdY).map { $0 - r.minY }
        let by = nearest(r.maxY, in: lines.ys, threshold: thresholdY).map { $0 - r.maxY }
        if let d = [ty, by].compactMap({ $0 }).min(by: { abs($0) < abs($1) }) { out.y += d }
        return move(out, dx: 0, dy: 0)
    }

    /// Snaps the edges being resized (or the free corner of a new zone) to nearby lines.
    public static func snapEdges(_ r: NormRect, edges: Edges, others: [NormRect], thresholdX: Double, thresholdY: Double) -> NormRect {
        let lines = snapLines(others: others)
        var p = (x: 0.0, y: 0.0)
        var out = r
        if edges.contains(.left), let v = nearest(r.minX, in: lines.xs, threshold: thresholdX) { p.x = v; out = resize(out, edges: .left, to: p) }
        if edges.contains(.right), let v = nearest(r.maxX, in: lines.xs, threshold: thresholdX) { p.x = v; out = resize(out, edges: .right, to: p) }
        if edges.contains(.top), let v = nearest(r.minY, in: lines.ys, threshold: thresholdY) { p.y = v; out = resize(out, edges: .top, to: p) }
        if edges.contains(.bottom), let v = nearest(r.maxY, in: lines.ys, threshold: thresholdY) { p.y = v; out = resize(out, edges: .bottom, to: p) }
        return out
    }

    public enum Field: String, CaseIterable, Sendable { case x, y, width, height }

    /// Applies a numeric percent value (0...100) to one field, clamped to stay valid (R-ED-4).
    public static func setPercent(_ r: NormRect, field: Field, percent: Double) -> NormRect {
        guard percent.isFinite else { return r }
        let v = percent / 100
        var out = r
        switch field {
        case .x: out.x = min(max(0, v), 1 - r.width)
        case .y: out.y = min(max(0, v), 1 - r.height)
        case .width: out.width = min(max(minSize, v), 1 - r.x)
        case .height: out.height = min(max(minSize, v), 1 - r.y)
        }
        return out
    }

    /// Default rect for a zone created with the "Add Zone" button (R-F1-6).
    public static let defaultNewZoneRect = NormRect(x: 0.25, y: 0.25, width: 0.5, height: 0.5)

    /// Zone list order (R-F1-3): topmost first, paired with the 1-based z-order number.
    public static func listRows(_ zones: [Zone]) -> [(number: Int, zone: Zone)] {
        zones.enumerated().reversed().map { ($0.offset + 1, $0.element) }
    }

    /// Activation circle position for a click at a normalized point, clamped to the area (R-F2-2).
    public static func activationPoint(at p: (x: Double, y: Double)) -> NormPoint? {
        guard p.x.isFinite, p.y.isFinite else { return nil }
        return NormPoint(x: clamp01(p.x), y: clamp01(p.y))
    }

    /// Z-order (D1): last element is topmost.
    public static func bringToFront(_ zones: [Zone], id: String) -> [Zone] {
        guard let i = zones.firstIndex(where: { $0.id == id }) else { return zones }
        var z = zones
        z.append(z.remove(at: i))
        return z
    }

    public static func sendToBack(_ zones: [Zone], id: String) -> [Zone] {
        guard let i = zones.firstIndex(where: { $0.id == id }) else { return zones }
        var z = zones
        z.insert(z.remove(at: i), at: 0)
        return z
    }
}

/// Starter layouts (D14, R-ED-5).
public enum Templates {
    public enum Kind: String, CaseIterable, Sendable {
        case twoColumns = "2 Columns"
        case threeColumns = "3 Columns"
        case twoRows = "2 Rows"
        case grid2x2 = "2×2 Grid"
        case priority = "Priority (25/50/25)"
    }

    public static func make(_ kind: Kind) -> [Zone] {
        func col(_ x: Double, _ w: Double, _ n: String) -> Zone { Zone(name: n, x: x, y: 0, width: w, height: 1) }
        switch kind {
        case .twoColumns: return [col(0, 0.5, "Left"), col(0.5, 0.5, "Right")]
        case .threeColumns:
            return [col(0, 1.0 / 3, "Left"), col(1.0 / 3, 1.0 / 3, "Center"), col(2.0 / 3, 1 - 2.0 / 3, "Right")]
        case .twoRows:
            return [Zone(name: "Top", x: 0, y: 0, width: 1, height: 0.5), Zone(name: "Bottom", x: 0, y: 0.5, width: 1, height: 0.5)]
        case .grid2x2:
            return [Zone(name: "Top Left", x: 0, y: 0, width: 0.5, height: 0.5),
                    Zone(name: "Top Right", x: 0.5, y: 0, width: 0.5, height: 0.5),
                    Zone(name: "Bottom Left", x: 0, y: 0.5, width: 0.5, height: 0.5),
                    Zone(name: "Bottom Right", x: 0.5, y: 0.5, width: 0.5, height: 0.5)]
        case .priority: return [col(0, 0.25, "Left"), col(0.25, 0.5, "Center"), col(0.75, 0.25, "Right")]
        }
    }
}
