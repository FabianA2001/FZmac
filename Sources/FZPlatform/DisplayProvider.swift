import AppKit
import ColorSync
import CoreGraphics
import FZCore

/// Gathers facts about connected displays (AppKit + CoreGraphics) as `DisplayDescriptor`s.
public enum DisplayProvider {
    /// Height of the primary screen (AppKit origin at 0,0), used for coordinate conversion.
    public static var primaryHeight: CGFloat {
        let screens = NSScreen.screens
        return (screens.first { $0.frame.origin == .zero } ?? screens.first)?.frame.height ?? 0
    }

    public static func displayID(of screen: NSScreen) -> CGDirectDisplayID? {
        (screen.deviceDescription[NSDeviceDescriptionKey("NSScreenNumber")] as? NSNumber)?.uint32Value
    }

    public static func uuidString(for id: CGDirectDisplayID) -> String {
        guard let cf = CGDisplayCreateUUIDFromDisplayID(id)?.takeRetainedValue(),
              let s = CFUUIDCreateString(nil, cf) else { return "" }
        return s as String
    }

    public static func currentDisplays() -> [DisplayDescriptor] {
        let h = primaryHeight
        return NSScreen.screens.compactMap { screen in
            guard let id = displayID(of: screen) else { return nil }
            let ref = CoordinateSpace.referenceArea(frame: screen.frame, visibleFrame: screen.visibleFrame)
            return DisplayDescriptor(
                displayID: id,
                name: screen.localizedName,
                vendorId: CGDisplayVendorNumber(id),
                modelId: CGDisplayModelNumber(id),
                serialNumber: CGDisplaySerialNumber(id),
                uuid: uuidString(for: id),
                isBuiltin: CGDisplayIsBuiltin(id) != 0,
                rotation: CGDisplayRotation(id),
                frame: CoordinateSpace.toCG(screen.frame, primaryHeight: h),
                referenceArea: CoordinateSpace.toCG(ref, primaryHeight: h))
        }
    }

    /// Current cursor position in CG global coordinates.
    public static func cursorCG() -> CGPoint {
        CoordinateSpace.toCG(NSEvent.mouseLocation, primaryHeight: primaryHeight)
    }
}
