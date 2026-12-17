import AppKit
import QuartzCore

/// Helpers enforcing the "no animations" rule (R-NF-2).
public extension NSWindow {
    func disableAnimations() {
        animationBehavior = .none
    }
}

public extension NSAlert {
    /// Runs the alert modally with window animations disabled.
    @discardableResult
    func runModalWithoutAnimation() -> NSApplication.ModalResponse {
        window.animationBehavior = .none
        return runModal()
    }
}

/// Executes `body` inside a transaction with implicit Core Animation actions disabled.
public func withoutAnimation(_ body: () -> Void) {
    NSAnimationContext.beginGrouping()
    NSAnimationContext.current.duration = 0
    NSAnimationContext.current.allowsImplicitAnimation = false
    CATransaction.begin()
    CATransaction.setDisableActions(true)
    body()
    CATransaction.commit()
    NSAnimationContext.endGrouping()
}

public extension NSColor {
    /// `#RRGGBB` → NSColor (falls back to system blue).
    static func fromHex(_ hex: String, alpha: CGFloat = 1) -> NSColor {
        guard hex.count == 7, hex.hasPrefix("#"), let v = UInt32(hex.dropFirst(), radix: 16) else {
            return NSColor.systemBlue.withAlphaComponent(alpha)
        }
        return NSColor(srgbRed: CGFloat((v >> 16) & 0xFF) / 255, green: CGFloat((v >> 8) & 0xFF) / 255,
                       blue: CGFloat(v & 0xFF) / 255, alpha: alpha)
    }
}
