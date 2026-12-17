import CoreGraphics
import Testing
@testable import FZCore

@Suite struct MonitorIdentityTests {
    @Test func serialGivesEdidKey() {
        let ids = MonitorIdentity.identities(for: [Fx.display(1, vendor: 10, model: 20, serial: 30, frame: .zero)])
        #expect(ids[0] == .init(key: "edid:10:20:30", kind: .edid))
    }

    @Test func missingSerialFallsBackToUUID() {
        let ids = MonitorIdentity.identities(for: [Fx.display(1, serial: 0, uuid: "ABC", frame: .zero)])
        #expect(ids[0] == .init(key: "uuid:ABC", kind: .uuid))
    }

    @Test func duplicateSerialFallsBackToUUID() {
        let ids = MonitorIdentity.identities(for: [Fx.display(1, serial: 5, uuid: "A", frame: .zero),
                                                   Fx.display(2, serial: 5, uuid: "B", frame: .zero)])
        #expect(ids.map(\.key) == ["uuid:A", "uuid:B"])
    }

    @Test func keyIndependentOfFrameAndOrder() {
        let a = Fx.display(1, vendor: 1, model: 1, serial: 11, frame: CGRect(x: 0, y: 0, width: 100, height: 100))
        let b = Fx.display(2, vendor: 1, model: 2, serial: 22, frame: CGRect(x: 100, y: 0, width: 100, height: 100))
        var a2 = a; a2.displayID = 99; a2.frame = CGRect(x: -500, y: 300, width: 200, height: 100)
        let first = MonitorIdentity.identities(for: [a, b]).map(\.key)
        let second = MonitorIdentity.identities(for: [b, a2]).map(\.key)
        #expect(first == [second[1], second[0]])
    }
}

@Suite struct ProfileResolverTests {
    let d1 = Fx.display(1, serial: 11, frame: CGRect(x: 0, y: 0, width: 1440, height: 900))
    let d2 = Fx.display(2, serial: 22, frame: CGRect(x: 1440, y: 0, width: 1080, height: 1920))

    @Test func unassignedUsesDefault() {
        let r = Fx.resolved([d1], Fx.config())
        #expect(r[0].profile.id == "p3" && r[0].source == .defaultProfile)
    }

    @Test func explicitWins() {
        let r = Fx.resolved([d1, d2], Fx.config(monitors: [MonitorAssignment(key: "edid:1:2:22", profileId: "p2")]))
        #expect(r[0].profile.id == "p3")
        #expect(r[1].profile.id == "p2" && r[1].source == .explicitKey)
    }

    @Test func sharedProfile() {
        let c = Fx.config(monitors: [MonitorAssignment(key: "edid:1:2:11", profileId: "p2"),
                                     MonitorAssignment(key: "edid:1:2:22", profileId: "p2")], defaultId: "p3")
        #expect(Fx.resolved([d1, d2], c).map(\.profile.id) == ["p2", "p2"])
    }

    @Test func uuidSecondaryMatch() {
        let c = Fx.config(monitors: [MonitorAssignment(key: "edid:9:9:9", uuid: "UUID-1", profileId: "p2")])
        let r = Fx.resolved([d1], c)
        #expect(r[0].profile.id == "p2" && r[0].source == .explicitUUID)
    }

    @Test func disconnectedAssignmentKept() {
        let c = Fx.config(monitors: [MonitorAssignment(key: "edid:7:7:7", profileId: "p2"),
                                     MonitorAssignment(key: "edid:1:2:11", profileId: "p2")])
        #expect(ProfileResolver.disconnectedAssignments(displays: [d1], config: c) == [0])
        #expect(c.monitors.count == 2)
    }
}
