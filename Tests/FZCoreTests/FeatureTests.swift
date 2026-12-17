import CoreGraphics
import Foundation
import Testing
@testable import FZCore

/// F2: activation circles (spec/features/F2-activation-circle.md).
@Suite struct ActivationCircleTests {
    let area = CGRect(x: 0, y: 0, width: 1000, height: 1000)

    /// "inner" is completely covered by "cover" (topmost); inner has a circle at (0.5, 0.1).
    var profile: Profile {
        Profile(id: "p", name: "P", zones: [
            Zone(id: "inner", x: 0.4, y: 0.4, width: 0.2, height: 0.2, activationPoint: NormPoint(x: 0.5, y: 0.1)),
            Zone(id: "cover", x: 0, y: 0, width: 1, height: 1),
        ])
    }

    @Test func circleBeatsCoveringZone() {
        #expect(ZoneHitTester.targetZone(at: CGPoint(x: 505, y: 95), profile: profile, area: area)?.id == "inner")
        // Without the circle the covered zone is unreachable.
        #expect(ZoneHitTester.targetZone(at: CGPoint(x: 500, y: 500), profile: profile, area: area)?.id == "cover")
    }

    @Test func snapIntoCoveredZoneViaCircle() {
        let d = DisplayDescriptor(displayID: 1, name: "D", vendorId: 1, modelId: 1, serialNumber: 1, uuid: "U", frame: area)
        let config = Config(settings: Settings(defaultProfileId: "p"), profiles: [profile])
        let screens = ProfileResolver.resolve(displays: [d], config: config).compactMap { $0 }
        var s = SnapSession()
        s.mouseDown(window: WindowSnapshot(origin: .zero, size: CGSize(width: 10, height: 10)), conditions: SnapConditions())
        s.windowObserved(origin: CGPoint(x: 5, y: 5), size: CGSize(width: 10, height: 10))
        #expect(s.overlay(cursor: CGPoint(x: 500, y: 100), suppressed: false, screens: screens)?.zoneId == "inner")
        #expect(s.mouseUp(cursor: CGPoint(x: 500, y: 100), suppressed: false, screens: screens)
                == .snap(rect: CGRect(x: 400, y: 400, width: 200, height: 200), applySize: true, zoneId: "inner"))
    }

    @Test func outsideCircleNormalRule() {
        #expect(ZoneHitTester.targetZone(at: CGPoint(x: 500, y: 200), profile: profile, area: area)?.id == "cover")
    }

    @Test func overlappingCirclesTopmostWins() {
        var p = profile
        p.zones[1].activationPoint = NormPoint(x: 0.51, y: 0.1) // cover's circle overlaps inner's
        #expect(ZoneHitTester.activationZone(at: CGPoint(x: 505, y: 100), profile: p, area: area)?.id == "cover")
        p.zones = ZoneEditing.bringToFront(p.zones, id: "inner")
        #expect(ZoneHitTester.activationZone(at: CGPoint(x: 505, y: 100), profile: p, area: area)?.id == "inner")
    }

    @Test func radiusBoundary() {
        let r = ZoneHitTester.activationRadius
        #expect(ZoneHitTester.activationZone(at: CGPoint(x: 500 + r, y: 100), profile: profile, area: area)?.id == "inner")
        #expect(ZoneHitTester.activationZone(at: CGPoint(x: 500 + r + 0.5, y: 100), profile: profile, area: area) == nil)
    }

    @Test func circleOutsideItsZone() {
        let p = Profile(id: "p", name: "P", zones: [
            Zone(id: "right", x: 0.5, y: 0, width: 0.5, height: 1, activationPoint: NormPoint(x: 0.1, y: 0.9)),
        ])
        #expect(ZoneHitTester.targetZone(at: CGPoint(x: 100, y: 900), profile: p, area: area)?.id == "right")
    }

    @Test func circleScalesWithAreaPosition() {
        let shifted = CGRect(x: -1080, y: -1050, width: 1080, height: 1890)
        let c = ZoneHitTester.activationCenter(of: profile.zones[0], area: shifted)
        #expect(c == CGPoint(x: -540, y: -861))
    }
}

/// F1: zone list helpers (spec/features/F1-zone-list.md).
@Suite struct ZoneListTests {
    @Test func orderTopmostFirst() {
        let z = Templates.make(.threeColumns)
        let rows = ZoneEditing.listRows(z)
        #expect(rows.map(\.zone.id) == [z[2].id, z[1].id, z[0].id])
        #expect(rows.map(\.number) == [3, 2, 1])
    }

    @Test func defaultNewZoneValid() {
        let zone = Zone(name: "Zone 1", rect: ZoneEditing.defaultNewZoneRect)
        let c = Config(settings: Settings(defaultProfileId: "p"), profiles: [Profile(id: "p", name: "P", zones: [zone])])
        #expect(ConfigValidator.validate(c).isEmpty)
        #expect(zone.activationPoint == nil) // R-F2-1: no circle unless placed
    }
}

extension ZoneEditingTests {
    @Test func placeActivationPoint() {
        #expect(ZoneEditing.activationPoint(at: (0.3, 0.7)) == NormPoint(x: 0.3, y: 0.7))
        #expect(ZoneEditing.activationPoint(at: (-0.2, 1.4)) == NormPoint(x: 0, y: 1))
        #expect(ZoneEditing.activationPoint(at: (.nan, 0.5)) == nil)
    }
}

extension ConfigCodecTests {
    @Test func activationPointRoundTripAndOptional() throws {
        var c = Config.makeDefault()
        #expect(!String(decoding: try ConfigCodec.encode(c), as: UTF8.self).contains("activationPoint"))
        c.profiles[0].zones[0].activationPoint = NormPoint(x: 0.25, y: 0.5)
        let data = try ConfigCodec.encode(c)
        #expect(String(decoding: data, as: UTF8.self).contains("activationPoint"))
        #expect(try ConfigCodec.decode(data).config == c)
    }

    @Test func activationPointInvalidRejected() {
        var c = Fx.config()
        c.profiles[0].zones[1].activationPoint = NormPoint(x: 1.5, y: -0.1)
        let e = ConfigValidator.validate(c)
        #expect(e.contains("profiles[0].zones[1].activationPoint.x: must be between 0 and 1"))
        #expect(e.contains("profiles[0].zones[1].activationPoint.y: must be between 0 and 1"))
    }
}
