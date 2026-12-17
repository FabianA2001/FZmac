import Foundation
import FZCore

/// Reads and writes `~/.config/fzmac/config.json` (D19).
/// The environment variable `FZMAC_CONFIG_PATH` overrides the path (for testing).
public enum ConfigFile {
    public enum LoadOutcome {
        case missing
        case loaded(Config, migrated: Bool)
        case failed(ConfigError)
    }

    public static var url: URL {
        if let p = ProcessInfo.processInfo.environment["FZMAC_CONFIG_PATH"], !p.isEmpty {
            return URL(fileURLWithPath: (p as NSString).expandingTildeInPath)
        }
        return FileManager.default.homeDirectoryForCurrentUser
            .appendingPathComponent(".config/fzmac/config.json")
    }

    public static func load(from url: URL = ConfigFile.url) -> LoadOutcome {
        guard FileManager.default.fileExists(atPath: url.path) else { return .missing }
        do {
            let data = try Data(contentsOf: url)
            let r = try ConfigCodec.decode(data)
            return .loaded(r.config, migrated: r.migrated)
        } catch let e as ConfigError {
            return .failed(e)
        } catch {
            return .failed(.malformedJSON("cannot read file: \(error.localizedDescription)"))
        }
    }

    /// Validates and writes atomically. Never writes an invalid config.
    public static func save(_ config: Config, to url: URL = ConfigFile.url) throws {
        let data = try ConfigCodec.encode(config)
        try FileManager.default.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
        try data.write(to: url, options: .atomic)
    }

    /// Copies the current file to `<name>.<suffix>-YYYYMMDD-HHMMSS` and returns the backup URL.
    @discardableResult
    public static func backup(_ url: URL = ConfigFile.url, suffix: String) throws -> URL {
        let f = DateFormatter()
        f.dateFormat = "yyyyMMdd-HHmmss"
        f.locale = Locale(identifier: "en_US_POSIX")
        let dest = url.deletingLastPathComponent()
            .appendingPathComponent("\(url.lastPathComponent).\(suffix)-\(f.string(from: Date()))")
        try FileManager.default.copyItem(at: url, to: dest)
        return dest
    }
}
