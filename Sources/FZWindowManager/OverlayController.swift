import AppKit
import FZCore
import FZPlatform

/// Draws the zones of one screen. Flipped so that y grows downward like CG coordinates.
final class OverlayView: NSView {
    var zones: [(id: String, name: String, rect: CGRect)] = []
    /// Activation circles (F2) in view coordinates; `number` is the zone's z-order position.
    var circles: [(zoneId: String, number: Int, center: CGPoint)] = []
    var highlightedId: String?
    var style = OverlayStyle()

    override var isFlipped: Bool { true }

    override func draw(_ dirtyRect: NSRect) {
        let base = NSColor.fromHex(style.color)
        for z in zones {
            let r = z.rect.insetBy(dx: 1, dy: 1)
            let path = NSBezierPath(rect: r)
            let highlighted = z.id == highlightedId
            base.withAlphaComponent(highlighted ? style.highlightOpacity : style.zoneOpacity).setFill()
            path.fill()
            base.withAlphaComponent(highlighted ? 0.9 : 0.5).setStroke()
            path.lineWidth = highlighted ? 3 : 1
            path.stroke()
            if !z.name.isEmpty {
                let attrs: [NSAttributedString.Key: Any] = [
                    .font: NSFont.systemFont(ofSize: 14, weight: highlighted ? .semibold : .regular),
                    .foregroundColor: NSColor.white.withAlphaComponent(highlighted ? 0.95 : 0.7),
                ]
                let s = NSAttributedString(string: z.name, attributes: attrs)
                let size = s.size()
                s.draw(at: CGPoint(x: r.midX - size.width / 2, y: r.midY - size.height / 2))
            }
        }
        // Circles are drawn above all zones (R-F2-5).
        let radius = ZoneHitTester.activationRadius
        for c in circles {
            let highlighted = c.zoneId == highlightedId
            let rect = CGRect(x: c.center.x - radius, y: c.center.y - radius, width: radius * 2, height: radius * 2)
            let path = NSBezierPath(ovalIn: rect)
            base.withAlphaComponent(highlighted ? 0.85 : 0.45).setFill()
            path.fill()
            NSColor.white.withAlphaComponent(highlighted ? 1 : 0.8).setStroke()
            path.lineWidth = highlighted ? 3 : 1.5
            path.stroke()
            let attrs: [NSAttributedString.Key: Any] = [
                .font: NSFont.systemFont(ofSize: 13, weight: .bold), .foregroundColor: NSColor.white,
            ]
            let label = NSAttributedString(string: "\(c.number)", attributes: attrs)
            let size = label.size()
            label.draw(at: CGPoint(x: c.center.x - size.width / 2, y: c.center.y - size.height / 2))
        }
    }
}

/// One borderless, click-through panel per screen. Only the cursor's screen is visible.
/// All changes are immediate, without animation (R-NF-2).
final class OverlayController {
    private var panels: [NSPanel] = []
    private var views: [OverlayView] = []
    private var current: OverlayState?

    func rebuild(screens: [ResolvedDisplay], style: OverlayStyle) {
        hideAll()
        panels.forEach { $0.close() }
        panels = []
        views = []
        let h = DisplayProvider.primaryHeight
        for s in screens {
            let frameAK = CoordinateSpace.toAppKit(s.display.frame, primaryHeight: h)
            let panel = NSPanel(contentRect: frameAK, styleMask: [.borderless, .nonactivatingPanel],
                                backing: .buffered, defer: false)
            panel.isOpaque = false
            panel.backgroundColor = .clear
            panel.hasShadow = false
            panel.ignoresMouseEvents = true
            panel.level = NSWindow.Level(rawValue: NSWindow.Level.screenSaver.rawValue - 1)
            panel.collectionBehavior = [.canJoinAllSpaces, .stationary, .fullScreenAuxiliary, .ignoresCycle]
            panel.isReleasedWhenClosed = false
            panel.disableAnimations()
            let view = OverlayView(frame: CGRect(origin: .zero, size: frameAK.size))
            view.style = style
            let origin = s.display.frame.origin
            view.zones = s.profile.zones.map { z in
                let r = ZoneGeometry.pointRect(for: z.rect, in: s.display.referenceArea)
                return (z.id, z.name, r.offsetBy(dx: -origin.x, dy: -origin.y))
            }
            view.circles = s.profile.zones.enumerated().compactMap { i, z in
                guard let c = ZoneHitTester.activationCenter(of: z, area: s.display.referenceArea) else { return nil }
                return (z.id, i + 1, CGPoint(x: c.x - origin.x, y: c.y - origin.y))
            }
            panel.contentView = view
            panel.setFrame(frameAK, display: false)
            panels.append(panel)
            views.append(view)
        }
    }

    func show(_ state: OverlayState?) {
        guard state != current else { return }
        withoutAnimation {
            for (i, panel) in panels.enumerated() {
                if let s = state, s.screenIndex == i {
                    views[i].highlightedId = s.zoneId
                    views[i].needsDisplay = true
                    if !panel.isVisible { panel.orderFrontRegardless() }
                    views[i].displayIfNeeded()
                } else if panel.isVisible {
                    panel.orderOut(nil)
                }
            }
        }
        current = state
    }

    func hideAll() { show(nil) }
}
