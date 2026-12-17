import AppKit
import FZCore
import FZPlatform

/// `--diagnose`: prints displays, identities and resolved profiles (R-WM-3). No permission prompt.
enum Diagnose {
    static func run() {
        _ = NSApplication.shared
        print("FZ Window Manager diagnose")
        print("Config file: \(ConfigFile.url.path)")
        let displays = DisplayProvider.currentDisplays()
        var config: Config?
        switch ConfigFile.load() {
        case .missing: print("Config: missing")
        case .failed(let e): print("Config: INVALID\n  " + e.messages.joined(separator: "\n  "))
        case .loaded(let c, let migrated): config = c; print("Config: ok (\(c.profiles.count) profiles\(migrated ? ", migrated" : ""))")
        }
        print("Accessibility trusted: \(Accessibility.isTrusted(prompt: false))")
        print("Signature: \(CodeSignature.isAdHoc ? "ad-hoc" : (CodeSignature.signerName ?? "certificate"))")
        print("Stage Manager active: \(Accessibility.isStageManagerActive())")
        print("Primary height: \(DisplayProvider.primaryHeight)")
        let ids = MonitorIdentity.identities(for: displays)
        let resolved = config.map { ProfileResolver.resolve(displays: displays, config: $0) }
        for (i, d) in displays.enumerated() {
            print("Display \(i): \(d.name)\(d.isBuiltin ? " (built-in)" : "")")
            print("  id=\(d.displayID) vendor=\(d.vendorId) model=\(d.modelId) serial=\(d.serialNumber) rotation=\(d.rotation)")
            print("  uuid=\(d.uuid)")
            print("  key=\(ids[i].key) (\(ids[i].kind.rawValue))  orientation=\(d.orientation.rawValue)")
            print("  frame(CG)=\(d.frame)  reference(CG)=\(d.referenceArea)")
            if let r = resolved?[i] {
                print("  profile=\"\(r.profile.name)\" (\(r.source.rawValue)), \(r.profile.zones.count) zones")
            }
        }
    }
}
