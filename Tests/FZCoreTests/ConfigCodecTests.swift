import Foundation
import Testing
@testable import FZCore

@Suite struct ConfigCodecTests {
    func json(_ s: String) -> Data { Data(s.utf8) }

    let validJSON = """
    {"schemaVersion":1,"settings":{"defaultProfileId":"p"},
     "profiles":[{"id":"p","name":"P","zones":[{"id":"z","x":0,"y":0,"width":0.5,"height":1}]}]}
    """

    @Test func roundTrip() throws {
        let c = Config.makeDefault()
        let decoded = try ConfigCodec.decode(try ConfigCodec.encode(c)).config
        #expect(decoded == c)
    }

    @Test func defaultsApplied() throws {
        let c = try ConfigCodec.decode(json(validJSON)).config
        #expect(c.settings.suppressModifier == .shift)
        #expect(c.settings.overlay == OverlayStyle())
        #expect(c.profiles[0].orientation == .landscape)
        #expect(c.profiles[0].zones[0].name == "")
        #expect(c.monitors.isEmpty)
    }

    @Test func malformedJSON() {
        #expect(throws: ConfigError.self) { try ConfigCodec.decode(json("{ not json")) }
        do { _ = try ConfigCodec.decode(json("{ not json")) } catch let e as ConfigError {
            if case .malformedJSON = e {} else { Issue.record("wrong error \(e)") }
        } catch { Issue.record("\(error)") }
    }

    @Test func newerVersionRejected() {
        let s = validJSON.replacingOccurrences(of: "\"schemaVersion\":1", with: "\"schemaVersion\":7")
        #expect(throws: ConfigError.newerVersion(found: 7, supported: 1)) { try ConfigCodec.decode(json(s)) }
    }

    @Test func olderUnknownVersionRejected() {
        let s = validJSON.replacingOccurrences(of: "\"schemaVersion\":1", with: "\"schemaVersion\":0")
        #expect(throws: ConfigError.unsupportedVersion(0)) { try ConfigCodec.decode(json(s)) }
    }

    @Test func missingFieldReportsPath() {
        let s = validJSON.replacingOccurrences(of: "\"width\":0.5,", with: "")
        do { _ = try ConfigCodec.decode(json(s)); Issue.record("expected error") } catch let e as ConfigError {
            guard case .decoding(let m) = e else { Issue.record("wrong error \(e)"); return }
            #expect(m.contains("profiles[0].zones[0]"))
            #expect(m.contains("width"))
        } catch { Issue.record("\(error)") }
    }

    @Test func invalidGeometryCollectsAllErrors() {
        let s = validJSON.replacingOccurrences(of: "\"x\":0,\"y\":0,\"width\":0.5", with: "\"x\":0.8,\"y\":-0.1,\"width\":0.5")
        do { _ = try ConfigCodec.decode(json(s)); Issue.record("expected error") } catch let e as ConfigError {
            let m = e.messages
            #expect(m.contains("profiles[0].zones[0].y: must be >= 0"))
            #expect(m.contains("profiles[0].zones[0]: x + width must be <= 1"))
        } catch { Issue.record("\(error)") }
    }

    @Test func encodeRefusesInvalid() {
        var c = Config.makeDefault()
        c.settings.defaultProfileId = "nope"
        #expect(throws: ConfigError.self) { try ConfigCodec.encode(c) }
    }
}

@Suite struct ConfigValidatorTests {
    @Test func overlapAllowed() {
        var c = Fx.config()
        c.profiles[0].zones.append(Zone(id: "big", x: 0, y: 0, width: 1, height: 1))
        #expect(ConfigValidator.validate(c).isEmpty)
    }

    @Test func duplicateIdsAndDanglingReferences() {
        var c = Fx.config(monitors: [MonitorAssignment(key: "k", profileId: "missing"),
                                     MonitorAssignment(key: "k", profileId: "p3")])
        c.profiles[1].zones[0].id = "L"
        let e = ConfigValidator.validate(c)
        #expect(e.contains { $0.hasPrefix("profiles[1].zones[0].id: duplicate") })
        #expect(e.contains("monitors[0].profileId: no profile with id \"missing\""))
        #expect(e.contains("monitors[1].key: duplicate key \"k\""))
    }

    @Test func overlaySettingsValidated() {
        var c = Fx.config()
        c.settings.overlay = OverlayStyle(zoneOpacity: 2, highlightOpacity: -1, color: "blue")
        #expect(ConfigValidator.validate(c).count == 3)
    }

    @Test func emptyProfilesRejected() {
        let c = Config(settings: Settings(defaultProfileId: "x"), profiles: [])
        let e = ConfigValidator.validate(c)
        #expect(e.contains("profiles: at least one profile is required"))
    }

    @Test func nonFiniteRejected() {
        var c = Fx.config()
        c.profiles[0].zones[0].width = .nan
        #expect(ConfigValidator.validate(c) == ["profiles[0].zones[0].width: must be a finite number"])
    }
}
