import AppKit
import FZCore
import FZPlatform
import SwiftUI

/// AppKit canvas: scaled preview of the reference area with zones (R-ED-1..3).
final class ZoneCanvasNSView: NSView {
    var zones: [Zone] = [] { didSet { needsDisplay = true } }
    var selectedId: String? { didSet { needsDisplay = true } }
    var aspect: Double = 1.6 { didSet { needsDisplay = true } }
    var accent = NSColor.fromHex(OverlayStyle.defaultColor)

    var onSelect: (String?) -> Void = { _ in }
    var onChange: (String, NormRect) -> Void = { _, _ in }
    var onCreate: (NormRect) -> Void = { _ in }
    var onDelete: () -> Void = {}

    private enum Mode {
        case none
        case move(id: String, start: NormRect, from: (x: Double, y: Double))
        case resize(id: String, start: NormRect, edges: ZoneEditing.Edges)
        case create(from: (x: Double, y: Double))
    }

    private var mode: Mode = .none
    private var draft: NormRect?
    static let snapPoints: CGFloat = 8
    static let handleSize: CGFloat = 8

    override var isFlipped: Bool { true }
    override var acceptsFirstResponder: Bool { true }

    /// The preview rectangle in view coordinates, fitted to the aspect ratio.
    var preview: CGRect {
        let b = bounds.insetBy(dx: 24, dy: 24)
        guard b.width > 0, b.height > 0 else { return .zero }
        let a = CGFloat(aspect)
        var w = b.width, h = b.width / a
        if h > b.height { h = b.height; w = h * a }
        return CGRect(x: b.midX - w / 2, y: b.midY - h / 2, width: w, height: h).integral
    }

    private func viewRect(_ n: NormRect) -> CGRect {
        let p = preview
        return CGRect(x: p.minX + n.x * p.width, y: p.minY + n.y * p.height, width: n.width * p.width, height: n.height * p.height)
    }

    private func norm(_ pt: CGPoint) -> (x: Double, y: Double) {
        let p = preview
        guard p.width > 0, p.height > 0 else { return (0, 0) }
        return (Double((pt.x - p.minX) / p.width), Double((pt.y - p.minY) / p.height))
    }

    private var thresholds: (x: Double, y: Double) {
        let p = preview
        return (Double(Self.snapPoints / max(p.width, 1)), Double(Self.snapPoints / max(p.height, 1)))
    }

    private func others(excluding id: String?) -> [NormRect] {
        zones.filter { $0.id != id }.map(\.rect)
    }

    // MARK: Drawing

    override func draw(_ dirtyRect: NSRect) {
        NSColor.windowBackgroundColor.setFill()
        bounds.fill()
        let p = preview
        NSColor(white: 0.18, alpha: 1).setFill()
        NSBezierPath(rect: p).fill()
        NSColor(white: 0.4, alpha: 1).setStroke()
        NSBezierPath(rect: p).stroke()

        for (index, z) in zones.enumerated() {
            let r = viewRect(z.rect)
            let selected = z.id == selectedId
            accent.withAlphaComponent(selected ? 0.45 : 0.22).setFill()
            NSBezierPath(rect: r).fill()
            let border = NSBezierPath(rect: r.insetBy(dx: 0.5, dy: 0.5))
            border.lineWidth = selected ? 2 : 1
            (selected ? NSColor.white : accent.withAlphaComponent(0.9)).setStroke()
            border.stroke()
            let label = "\(z.name.isEmpty ? "Zone" : z.name)  #\(index + 1)\n"
                + String(format: "%.1f%%, %.1f%%  %.1f×%.1f%%", z.x * 100, z.y * 100, z.width * 100, z.height * 100)
            let para = NSMutableParagraphStyle()
            para.alignment = .center
            let attrs: [NSAttributedString.Key: Any] = [.font: NSFont.systemFont(ofSize: 11), .foregroundColor: NSColor.white,
                                                        .paragraphStyle: para]
            let s = NSAttributedString(string: label, attributes: attrs)
            let size = s.boundingRect(with: r.size, options: [.usesLineFragmentOrigin]).size
            s.draw(with: CGRect(x: r.minX, y: r.midY - size.height / 2, width: r.width, height: size.height),
                   options: [.usesLineFragmentOrigin])
            if selected {
                NSColor.white.setFill()
                for h in handles(for: r) { NSBezierPath(rect: h.rect).fill() }
            }
        }
        if let d = draft {
            let path = NSBezierPath(rect: viewRect(d))
            path.setLineDash([4, 3], count: 2, phase: 0)
            NSColor.white.setStroke()
            path.stroke()
        }
    }

    private func handles(for r: CGRect) -> [(rect: CGRect, edges: ZoneEditing.Edges)] {
        let s = Self.handleSize
        func h(_ x: CGFloat, _ y: CGFloat, _ e: ZoneEditing.Edges) -> (CGRect, ZoneEditing.Edges) {
            (CGRect(x: x - s / 2, y: y - s / 2, width: s, height: s), e)
        }
        return [h(r.minX, r.minY, [.left, .top]), h(r.maxX, r.minY, [.right, .top]),
                h(r.minX, r.maxY, [.left, .bottom]), h(r.maxX, r.maxY, [.right, .bottom]),
                h(r.midX, r.minY, .top), h(r.midX, r.maxY, .bottom),
                h(r.minX, r.midY, .left), h(r.maxX, r.midY, .right)]
    }

    // MARK: Mouse

    override func mouseDown(with event: NSEvent) {
        window?.makeFirstResponder(self)
        let pt = convert(event.locationInWindow, from: nil)
        let n = norm(pt)
        if let sel = zones.first(where: { $0.id == selectedId }),
           let h = handles(for: viewRect(sel.rect)).first(where: { $0.rect.insetBy(dx: -3, dy: -3).contains(pt) }) {
            mode = .resize(id: sel.id, start: sel.rect, edges: h.edges)
            return
        }
        if let z = zones.reversed().first(where: { $0.rect.contains(n.x, n.y) }) { // topmost first (D1)
            onSelect(z.id)
            mode = .move(id: z.id, start: z.rect, from: n)
            return
        }
        onSelect(nil)
        mode = .create(from: n)
    }

    override func mouseDragged(with event: NSEvent) {
        let n = norm(convert(event.locationInWindow, from: nil))
        let t = thresholds
        switch mode {
        case .none: return
        case .move(let id, let start, let from):
            let moved = ZoneEditing.move(start, dx: n.x - from.x, dy: n.y - from.y)
            onChange(id, ZoneEditing.snapMoved(moved, others: others(excluding: id), thresholdX: t.x, thresholdY: t.y))
        case .resize(let id, let start, let edges):
            let r = ZoneEditing.resize(start, edges: edges, to: n)
            onChange(id, ZoneEditing.snapEdges(r, edges: edges, others: others(excluding: id), thresholdX: t.x, thresholdY: t.y))
        case .create(let from):
            let r = ZoneEditing.rect(from: from, to: n)
            // Snap all four edges (anchor corner included), so new zones align with neighbours.
            draft = r.width >= ZoneEditing.minSize && r.height >= ZoneEditing.minSize
                ? ZoneEditing.snapEdges(r, edges: [.left, .right, .top, .bottom], others: others(excluding: nil),
                                        thresholdX: t.x, thresholdY: t.y)
                : r
            needsDisplay = true
        }
    }

    override func mouseUp(with event: NSEvent) {
        if case .create = mode, let d = draft, d.width >= ZoneEditing.minSize, d.height >= ZoneEditing.minSize {
            onCreate(d)
        }
        draft = nil
        mode = .none
        needsDisplay = true
    }

    override func keyDown(with event: NSEvent) {
        if event.keyCode == 51 || event.keyCode == 117 { onDelete() } else { super.keyDown(with: event) } // delete / fwd delete
    }
}

struct ZoneCanvas: NSViewRepresentable {
    @ObservedObject var model: EditorModel

    func makeNSView(context: Context) -> ZoneCanvasNSView {
        let v = ZoneCanvasNSView()
        v.onSelect = { model.selectedZoneId = $0 }
        v.onChange = { model.updateZone(id: $0, rect: $1) }
        v.onCreate = { model.addZone($0) }
        v.onDelete = { model.deleteSelectedZone() }
        return v
    }

    func updateNSView(_ v: ZoneCanvasNSView, context: Context) {
        v.zones = model.zones
        v.selectedId = model.selectedZoneId
        v.aspect = model.canvasAspect
        v.accent = NSColor.fromHex(model.config.settings.overlay.color)
    }
}
