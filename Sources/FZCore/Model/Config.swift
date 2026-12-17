import Foundation

/// Root of the configuration file (schema v1). See spec/configuration-schema.md.
public struct Config: Codable, Equatable, Sendable {
    public static let currentSchemaVersion = 1

    public var schemaVersion: Int
    public var settings: Settings
    public var profiles: [Profile]
    public var monitors: [MonitorAssignment]

    public init(schemaVersion: Int = Config.currentSchemaVersion,
                settings: Settings,
                profiles: [Profile],
                monitors: [MonitorAssignment] = []) {
        self.schemaVersion = schemaVersion
        self.settings = settings
        self.profiles = profiles
        self.monitors = monitors
    }

    enum CodingKeys: String, CodingKey { case schemaVersion, settings, profiles, monitors }

    public init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        schemaVersion = try c.decode(Int.self, forKey: .schemaVersion)
        settings = try c.decode(Settings.self, forKey: .settings)
        profiles = try c.decode([Profile].self, forKey: .profiles)
        monitors = try c.decodeIfPresent([MonitorAssignment].self, forKey: .monitors) ?? []
    }

    public func profile(id: String) -> Profile? { profiles.first { $0.id == id } }

    public var defaultProfile: Profile? { profile(id: settings.defaultProfileId) }

    /// Built-in starting configuration used by the editor when no file exists.
    public static func makeDefault() -> Config {
        let profile = Profile(id: UUID().uuidString, name: "Default", orientation: .landscape,
                              zones: Templates.make(.twoColumns))
        return Config(settings: Settings(defaultProfileId: profile.id), profiles: [profile])
    }
}

public struct Settings: Codable, Equatable, Sendable {
    public var defaultProfileId: String
    public var suppressModifier: SuppressModifier
    public var overlay: OverlayStyle

    public init(defaultProfileId: String,
                suppressModifier: SuppressModifier = .shift,
                overlay: OverlayStyle = OverlayStyle()) {
        self.defaultProfileId = defaultProfileId
        self.suppressModifier = suppressModifier
        self.overlay = overlay
    }

    enum CodingKeys: String, CodingKey { case defaultProfileId, suppressModifier, overlay }

    public init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        defaultProfileId = try c.decode(String.self, forKey: .defaultProfileId)
        suppressModifier = try c.decodeIfPresent(SuppressModifier.self, forKey: .suppressModifier) ?? .shift
        overlay = try c.decodeIfPresent(OverlayStyle.self, forKey: .overlay) ?? OverlayStyle()
    }
}

/// Modifier key that hides the overlay and prevents snapping while held (D9).
public enum SuppressModifier: String, Codable, CaseIterable, Sendable {
    case shift, control, option, command, none
}

/// Overlay appearance (D7). No animation settings by design.
public struct OverlayStyle: Codable, Equatable, Sendable {
    public static let defaultZoneOpacity = 0.18
    public static let defaultHighlightOpacity = 0.40
    public static let defaultColor = "#3D8BFF"

    public var zoneOpacity: Double
    public var highlightOpacity: Double
    public var color: String

    public init(zoneOpacity: Double = OverlayStyle.defaultZoneOpacity,
                highlightOpacity: Double = OverlayStyle.defaultHighlightOpacity,
                color: String = OverlayStyle.defaultColor) {
        self.zoneOpacity = zoneOpacity
        self.highlightOpacity = highlightOpacity
        self.color = color
    }

    enum CodingKeys: String, CodingKey { case zoneOpacity, highlightOpacity, color }

    public init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        zoneOpacity = try c.decodeIfPresent(Double.self, forKey: .zoneOpacity) ?? Self.defaultZoneOpacity
        highlightOpacity = try c.decodeIfPresent(Double.self, forKey: .highlightOpacity) ?? Self.defaultHighlightOpacity
        color = try c.decodeIfPresent(String.self, forKey: .color) ?? Self.defaultColor
    }

    /// Parses `#RRGGBB` into components 0...1, or nil if malformed.
    public static func parseHex(_ hex: String) -> (r: Double, g: Double, b: Double)? {
        guard hex.count == 7, hex.first == "#", let v = UInt32(hex.dropFirst(), radix: 16) else { return nil }
        return (Double((v >> 16) & 0xFF) / 255, Double((v >> 8) & 0xFF) / 255, Double(v & 0xFF) / 255)
    }
}

public enum Orientation: String, Codable, CaseIterable, Sendable {
    case landscape, portrait

    public static func of(width: Double, height: Double) -> Orientation {
        width < height ? .portrait : .landscape
    }
}

public struct Profile: Codable, Equatable, Identifiable, Sendable {
    public var id: String
    public var name: String
    public var orientation: Orientation
    /// Array order is the z-order: the last zone is topmost (D1).
    public var zones: [Zone]

    public init(id: String = UUID().uuidString, name: String, orientation: Orientation = .landscape, zones: [Zone] = []) {
        self.id = id
        self.name = name
        self.orientation = orientation
        self.zones = zones
    }

    enum CodingKeys: String, CodingKey { case id, name, orientation, zones }

    public init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        id = try c.decode(String.self, forKey: .id)
        name = try c.decode(String.self, forKey: .name)
        orientation = try c.decodeIfPresent(Orientation.self, forKey: .orientation) ?? .landscape
        zones = try c.decode([Zone].self, forKey: .zones)
    }
}

/// A zone in normalized coordinates of the reference area, origin top-left.
public struct Zone: Codable, Equatable, Identifiable, Sendable {
    public var id: String
    public var name: String
    public var x: Double
    public var y: Double
    public var width: Double
    public var height: Double
    /// Optional activation circle center (F2), normalized in the reference area. Nil = no circle.
    public var activationPoint: NormPoint?

    public init(id: String = UUID().uuidString, name: String = "", x: Double, y: Double, width: Double, height: Double,
                activationPoint: NormPoint? = nil) {
        self.id = id
        self.name = name
        self.x = x
        self.y = y
        self.width = width
        self.height = height
        self.activationPoint = activationPoint
    }

    public init(id: String = UUID().uuidString, name: String = "", rect: NormRect, activationPoint: NormPoint? = nil) {
        self.init(id: id, name: name, x: rect.x, y: rect.y, width: rect.width, height: rect.height,
                  activationPoint: activationPoint)
    }

    enum CodingKeys: String, CodingKey { case id, name, x, y, width, height, activationPoint }

    public init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        id = try c.decode(String.self, forKey: .id)
        name = try c.decodeIfPresent(String.self, forKey: .name) ?? ""
        x = try c.decode(Double.self, forKey: .x)
        y = try c.decode(Double.self, forKey: .y)
        width = try c.decode(Double.self, forKey: .width)
        height = try c.decode(Double.self, forKey: .height)
        activationPoint = try c.decodeIfPresent(NormPoint.self, forKey: .activationPoint)
    }

    public var rect: NormRect {
        get { NormRect(x: x, y: y, width: width, height: height) }
        set { x = newValue.x; y = newValue.y; width = newValue.width; height = newValue.height }
    }
}

/// A normalized point (0...1) in the reference area, origin top-left.
public struct NormPoint: Codable, Equatable, Sendable {
    public var x: Double
    public var y: Double
    public init(x: Double, y: Double) { self.x = x; self.y = y }
}

/// Binds a physical monitor (by key) to a profile. Kept while disconnected (R-MON-3).
public struct MonitorAssignment: Codable, Equatable, Sendable {
    public var key: String
    public var displayName: String?
    public var vendorId: UInt32?
    public var modelId: UInt32?
    public var serialNumber: UInt32?
    public var uuid: String?
    public var profileId: String

    public init(key: String, displayName: String? = nil, vendorId: UInt32? = nil, modelId: UInt32? = nil,
                serialNumber: UInt32? = nil, uuid: String? = nil, profileId: String) {
        self.key = key
        self.displayName = displayName
        self.vendorId = vendorId
        self.modelId = modelId
        self.serialNumber = serialNumber
        self.uuid = uuid
        self.profileId = profileId
    }
}
