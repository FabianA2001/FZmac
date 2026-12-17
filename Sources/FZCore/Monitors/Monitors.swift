import CoreGraphics
import Foundation

/// Facts about one connected display, gathered by the platform layer.
public struct DisplayDescriptor: Equatable, Sendable {
    public var displayID: UInt32
    public var name: String
    public var vendorId: UInt32
    public var modelId: UInt32
    public var serialNumber: UInt32
    public var uuid: String
    public var isBuiltin: Bool
    public var rotation: Double
    /// Full frame, CG global coordinates.
    public var frame: CGRect
    /// Reference area (frame minus menu bar, D20), CG global coordinates.
    public var referenceArea: CGRect

    public init(displayID: UInt32, name: String, vendorId: UInt32, modelId: UInt32, serialNumber: UInt32,
                uuid: String, isBuiltin: Bool = false, rotation: Double = 0, frame: CGRect, referenceArea: CGRect? = nil) {
        self.displayID = displayID
        self.name = name
        self.vendorId = vendorId
        self.modelId = modelId
        self.serialNumber = serialNumber
        self.uuid = uuid
        self.isBuiltin = isBuiltin
        self.rotation = rotation
        self.frame = frame
        self.referenceArea = referenceArea ?? frame
    }

    public var orientation: Orientation { Orientation.of(width: Double(frame.width), height: Double(frame.height)) }
}

public enum MonitorIdentity {
    public enum Kind: String, Sendable { case edid, uuid }

    public struct Identity: Equatable, Sendable {
        public let key: String
        public let kind: Kind
    }

    /// Derives a key per display (same order as input). See ADR-0002 / D5.
    public static func identities(for displays: [DisplayDescriptor]) -> [Identity] {
        var counts: [String: Int] = [:]
        for d in displays where d.serialNumber != 0 { counts[edidKey(d), default: 0] += 1 }
        return displays.map { d in
            if d.serialNumber != 0, counts[edidKey(d)] == 1 {
                return Identity(key: edidKey(d), kind: .edid)
            }
            return Identity(key: "uuid:\(d.uuid)", kind: .uuid)
        }
    }

    static func edidKey(_ d: DisplayDescriptor) -> String {
        "edid:\(d.vendorId):\(d.modelId):\(d.serialNumber)"
    }
}

public struct ResolvedDisplay: Equatable, Sendable {
    public enum Source: String, Sendable {
        case explicitKey = "explicit"
        case explicitUUID = "explicit (matched by UUID)"
        case defaultProfile = "default"
    }

    public let display: DisplayDescriptor
    public let identity: MonitorIdentity.Identity
    public let profile: Profile
    public let source: Source
    /// Index into `config.monitors` if an assignment matched.
    public let assignmentIndex: Int?
}

public enum ProfileResolver {
    /// Resolves a profile for every connected display (R-MON-2). Returns nil entries only if
    /// the config has no valid default profile (an invalid config is never loaded).
    public static func resolve(displays: [DisplayDescriptor], config: Config) -> [ResolvedDisplay?] {
        let ids = MonitorIdentity.identities(for: displays)
        return zip(displays, ids).map { display, identity in
            if let i = config.monitors.firstIndex(where: { $0.key == identity.key }),
               let p = config.profile(id: config.monitors[i].profileId) {
                return ResolvedDisplay(display: display, identity: identity, profile: p, source: .explicitKey, assignmentIndex: i)
            }
            if !display.uuid.isEmpty,
               let i = config.monitors.firstIndex(where: { $0.uuid == display.uuid }),
               let p = config.profile(id: config.monitors[i].profileId) {
                return ResolvedDisplay(display: display, identity: identity, profile: p, source: .explicitUUID, assignmentIndex: i)
            }
            guard let p = config.defaultProfile else { return nil }
            return ResolvedDisplay(display: display, identity: identity, profile: p, source: .defaultProfile, assignmentIndex: nil)
        }
    }

    /// Indexes of assignments that matched no connected display (shown as "not connected").
    public static func disconnectedAssignments(displays: [DisplayDescriptor], config: Config) -> [Int] {
        let used = Set(resolve(displays: displays, config: config).compactMap { $0?.assignmentIndex })
        return config.monitors.indices.filter { !used.contains($0) }
    }
}
