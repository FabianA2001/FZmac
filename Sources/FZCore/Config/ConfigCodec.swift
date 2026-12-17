import Foundation

public enum ConfigError: Error, Equatable, CustomStringConvertible, Sendable {
    case malformedJSON(String)
    case newerVersion(found: Int, supported: Int)
    case unsupportedVersion(Int)
    case decoding(String)
    case invalid([String])

    public var description: String {
        switch self {
        case .malformedJSON(let m): return "The file is not valid JSON: \(m)"
        case .newerVersion(let f, let s):
            return "The file was created by a newer version (schemaVersion \(f)); this app supports up to \(s)."
        case .unsupportedVersion(let v): return "Unsupported schemaVersion \(v)."
        case .decoding(let m): return "The file does not match the expected structure: \(m)"
        case .invalid(let errors): return "The configuration is invalid:\n" + errors.joined(separator: "\n")
        }
    }

    /// Individual lines for display in menus and alerts.
    public var messages: [String] {
        if case .invalid(let errors) = self { return errors }
        return [description]
    }
}

/// Migrations on the raw JSON dictionary. Version 1 has none (spec/configuration-schema.md).
public enum ConfigMigrator {
    public typealias Migration = (inout [String: Any]) throws -> Void
    /// Key: source version. The transform must produce version key + 1.
    public static let migrations: [Int: Migration] = [:]

    /// Returns the migrated dictionary and whether a migration happened.
    public static func migrate(_ raw: [String: Any]) throws -> (json: [String: Any], migrated: Bool) {
        guard let version = raw["schemaVersion"] as? Int else {
            throw ConfigError.decoding("schemaVersion: missing or not an integer")
        }
        if version > Config.currentSchemaVersion {
            throw ConfigError.newerVersion(found: version, supported: Config.currentSchemaVersion)
        }
        var json = raw
        var v = version
        while v < Config.currentSchemaVersion {
            guard let m = migrations[v] else { throw ConfigError.unsupportedVersion(version) }
            try m(&json)
            v += 1
            json["schemaVersion"] = v
        }
        return (json, v != version)
    }
}

public enum ConfigCodec {
    public struct LoadResult: Sendable {
        public let config: Config
        public let migrated: Bool
    }

    /// Parses, migrates, decodes and validates. Throws `ConfigError`.
    public static func decode(_ data: Data) throws -> LoadResult {
        let object: Any
        do {
            object = try JSONSerialization.jsonObject(with: data)
        } catch {
            throw ConfigError.malformedJSON((error as NSError).localizedDescription)
        }
        guard let raw = object as? [String: Any] else {
            throw ConfigError.decoding("top level must be an object")
        }
        let (json, migrated) = try ConfigMigrator.migrate(raw)
        let config: Config
        do {
            let migratedData = try JSONSerialization.data(withJSONObject: json)
            config = try JSONDecoder().decode(Config.self, from: migratedData)
        } catch let e as DecodingError {
            throw ConfigError.decoding(describe(e))
        }
        let errors = ConfigValidator.validate(config)
        if !errors.isEmpty { throw ConfigError.invalid(errors) }
        return LoadResult(config: config, migrated: migrated)
    }

    /// Validates, then encodes as pretty-printed JSON with sorted keys.
    public static func encode(_ config: Config) throws -> Data {
        let errors = ConfigValidator.validate(config)
        if !errors.isEmpty { throw ConfigError.invalid(errors) }
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys, .withoutEscapingSlashes]
        return try encoder.encode(config)
    }

    static func describe(_ e: DecodingError) -> String {
        func path(_ ctx: DecodingError.Context) -> String {
            ctx.codingPath.map { k in k.intValue.map { "[\($0)]" } ?? ".\(k.stringValue)" }
                .joined().trimmingCharacters(in: CharacterSet(charactersIn: "."))
        }
        switch e {
        case .keyNotFound(let key, let ctx):
            let p = path(ctx)
            return "\(p.isEmpty ? "" : p + ".")\(key.stringValue): missing"
        case .typeMismatch(_, let ctx), .valueNotFound(_, let ctx):
            return "\(path(ctx)): \(ctx.debugDescription)"
        case .dataCorrupted(let ctx):
            return "\(path(ctx)): \(ctx.debugDescription)"
        @unknown default:
            return "\(e)"
        }
    }
}

public enum ConfigValidator {
    public static let epsilon = 1e-6

    /// Returns all problems as `path: message`. Empty means valid. Overlaps are allowed (R-ZONE-4).
    public static func validate(_ c: Config) -> [String] {
        var errors: [String] = []
        if c.schemaVersion != Config.currentSchemaVersion {
            errors.append("schemaVersion: must be \(Config.currentSchemaVersion)")
        }
        let o = c.settings.overlay
        if !(0...1).contains(o.zoneOpacity) { errors.append("settings.overlay.zoneOpacity: must be between 0 and 1") }
        if !(0...1).contains(o.highlightOpacity) { errors.append("settings.overlay.highlightOpacity: must be between 0 and 1") }
        if OverlayStyle.parseHex(o.color) == nil { errors.append("settings.overlay.color: must be #RRGGBB") }

        if c.profiles.isEmpty { errors.append("profiles: at least one profile is required") }
        var profileIds = Set<String>()
        var zoneIds = Set<String>()
        for (pi, p) in c.profiles.enumerated() {
            let pp = "profiles[\(pi)]"
            if p.id.isEmpty { errors.append("\(pp).id: must not be empty") }
            if !profileIds.insert(p.id).inserted { errors.append("\(pp).id: duplicate id \"\(p.id)\"") }
            if p.name.trimmingCharacters(in: .whitespaces).isEmpty { errors.append("\(pp).name: must not be empty") }
            for (zi, z) in p.zones.enumerated() {
                let zp = "\(pp).zones[\(zi)]"
                if z.id.isEmpty { errors.append("\(zp).id: must not be empty") }
                if !zoneIds.insert(z.id).inserted { errors.append("\(zp).id: duplicate id \"\(z.id)\"") }
                errors += validateGeometry(z, path: zp)
            }
        }
        if !profileIds.contains(c.settings.defaultProfileId) {
            errors.append("settings.defaultProfileId: no profile with id \"\(c.settings.defaultProfileId)\"")
        }
        var keys = Set<String>()
        for (mi, m) in c.monitors.enumerated() {
            let mp = "monitors[\(mi)]"
            if m.key.isEmpty { errors.append("\(mp).key: must not be empty") }
            if !keys.insert(m.key).inserted { errors.append("\(mp).key: duplicate key \"\(m.key)\"") }
            if !profileIds.contains(m.profileId) { errors.append("\(mp).profileId: no profile with id \"\(m.profileId)\"") }
        }
        return errors
    }

    static func validateGeometry(_ z: Zone, path: String) -> [String] {
        var e: [String] = []
        for (name, v) in [("x", z.x), ("y", z.y), ("width", z.width), ("height", z.height)] where !v.isFinite {
            e.append("\(path).\(name): must be a finite number")
        }
        if !e.isEmpty { return e }
        if z.x < -epsilon { e.append("\(path).x: must be >= 0") }
        if z.y < -epsilon { e.append("\(path).y: must be >= 0") }
        if z.width <= 0 { e.append("\(path).width: must be > 0") }
        if z.height <= 0 { e.append("\(path).height: must be > 0") }
        if z.x + z.width > 1 + epsilon { e.append("\(path): x + width must be <= 1") }
        if z.y + z.height > 1 + epsilon { e.append("\(path): y + height must be <= 1") }
        if let a = z.activationPoint {
            for (name, v) in [("x", a.x), ("y", a.y)] where !v.isFinite || v < -epsilon || v > 1 + epsilon {
                e.append("\(path).activationPoint.\(name): must be between 0 and 1")
            }
        }
        return e
    }
}
