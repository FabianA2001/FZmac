import CoreGraphics
import Testing
@testable import FZCore

@Suite struct ZoneHitTesterTests {
    @Test func topmostWins() {
        var p = Fx.threeCols
        p.zones.append(Zone(id: "full", x: 0, y: 0, width: 1, height: 1))
        let area = CGRect(x: 0, y: 0, width: 300, height: 100)
        #expect(ZoneHitTester.topmostZone(at: CGPoint(x: 10, y: 10), profile: p, area: area)?.id == "full")
        p.zones = ZoneEditing.sendToBack(p.zones, id: "full")
        #expect(ZoneHitTester.topmostZone(at: CGPoint(x: 10, y: 10), profile: p, area: area)?.id == "L")
    }

    @Test func sharedEdgeBelongsToOneZone() {
        let area = CGRect(x: 0, y: 0, width: 300, height: 100)
        #expect(ZoneHitTester.topmostZone(at: CGPoint(x: 100, y: 50), profile: Fx.threeCols, area: area)?.id == "C")
        #expect(ZoneHitTester.topmostZone(at: CGPoint(x: 99.9, y: 50), profile: Fx.threeCols, area: area)?.id == "L")
    }
}

@Suite struct SnapSessionTests {
    let left = Fx.display(1, serial: 11, frame: CGRect(x: 0, y: 0, width: 1500, height: 1000), menuBar: 30)
    let right = Fx.display(2, serial: 22, frame: CGRect(x: 1500, y: -200, width: 1000, height: 2000))
    var screens: [ResolvedDisplay] {
        Fx.resolved([left, right], Fx.config(monitors: [MonitorAssignment(key: "edid:1:2:22", profileId: "p2")]))
    }
    let win = WindowSnapshot(origin: CGPoint(x: 100, y: 100), size: CGSize(width: 800, height: 600))

    func activeSession(_ w: WindowSnapshot? = nil, conditions: SnapConditions = SnapConditions()) -> SnapSession {
        var s = SnapSession()
        s.mouseDown(window: w ?? win, conditions: conditions)
        s.windowObserved(origin: CGPoint(x: 120, y: 105), size: CGSize(width: 800, height: 600))
        return s
    }

    @Test func snapsIntoZoneUnderCursor() {
        var s = activeSession()
        #expect(s.isActive)
        let d = s.mouseUp(cursor: CGPoint(x: 750, y: 500), suppressed: false, screens: screens)
        #expect(d == .snap(rect: CGRect(x: 500, y: 30, width: 500, height: 970), applySize: true, zoneId: "C"))
        #expect(s.state == .idle)
    }

    @Test func noActionBeforeMouseUp() {
        var s = SnapSession()
        s.mouseDown(window: win, conditions: SnapConditions())
        #expect(s.isPending)
        s.windowObserved(origin: CGPoint(x: 100, y: 100), size: win.size)
        #expect(s.isPending) // not moved yet
        s.windowObserved(origin: CGPoint(x: 101, y: 100), size: win.size)
        #expect(s.isActive)
        // Overlay only; no decision is produced until mouseUp.
        #expect(s.overlay(cursor: CGPoint(x: 10, y: 500), suppressed: false, screens: screens) == OverlayState(screenIndex: 0, zoneId: "L"))
    }

    @Test func overlayFollowsScreen() {
        let s = activeSession()
        #expect(s.overlay(cursor: CGPoint(x: 1499, y: 500), suppressed: false, screens: screens)?.screenIndex == 0)
        let o = s.overlay(cursor: CGPoint(x: 1500, y: 500), suppressed: false, screens: screens)
        #expect(o == OverlayState(screenIndex: 1, zoneId: "T"))
        #expect(s.overlay(cursor: CGPoint(x: 1600, y: 1500), suppressed: false, screens: screens)?.zoneId == "B")
    }

    @Test func snapOnSecondScreenPortrait() {
        var s = activeSession()
        let d = s.mouseUp(cursor: CGPoint(x: 2000, y: 1500), suppressed: false, screens: screens)
        #expect(d == .snap(rect: CGRect(x: 1500, y: 800, width: 1000, height: 1000), applySize: true, zoneId: "B"))
    }

    @Test func suppressionHidesOverlay() {
        let s = activeSession()
        #expect(s.overlay(cursor: CGPoint(x: 10, y: 500), suppressed: true, screens: screens) == nil)
    }

    @Test func suppressionAtMouseUpPreventsSnap() {
        var s = activeSession()
        #expect(s.mouseUp(cursor: CGPoint(x: 10, y: 500), suppressed: true, screens: screens) == .abort(.suppressed))
    }

    @Test func displayChangeCancels() {
        var s = activeSession()
        s.cancel(.displayChanged)
        #expect(s.overlay(cursor: CGPoint(x: 10, y: 500), suppressed: false, screens: screens) == nil)
        #expect(s.mouseUp(cursor: CGPoint(x: 10, y: 500), suppressed: false, screens: screens) == .abort(.displayChanged))
    }

    @Test func unmovableWindowIgnored() {
        var w = win; w.positionSettable = false
        var s = activeSession(w)
        #expect(s.state == .cancelled(.notMovable))
        #expect(s.mouseUp(cursor: CGPoint(x: 10, y: 500), suppressed: false, screens: screens) == .abort(.notMovable))
        var f = win; f.isFullscreen = true
        #expect(activeSession(f).state == .cancelled(.fullscreen))
        var m = win; m.isMinimized = true
        #expect(activeSession(m).state == .cancelled(.minimized))
    }

    @Test func noWindowIgnored() {
        var s = SnapSession()
        s.mouseDown(window: nil, conditions: SnapConditions())
        #expect(s.state == .cancelled(.noWindow))
    }

    @Test func stageManagerIgnored() {
        #expect(activeSession(conditions: SnapConditions(stageManagerActive: true)).state == .cancelled(.stageManager))
        #expect(activeSession(conditions: SnapConditions(snappingEnabled: false)).state == .cancelled(.snappingDisabled))
    }

    @Test func resizeIsNotAMove() {
        var s = SnapSession()
        s.mouseDown(window: win, conditions: SnapConditions())
        s.windowObserved(origin: CGPoint(x: 90, y: 100), size: CGSize(width: 810, height: 600))
        #expect(s.state == .cancelled(.resize))
        #expect(s.mouseUp(cursor: CGPoint(x: 10, y: 500), suppressed: false, screens: screens) == .abort(.resize))
    }

    @Test func clickWithoutMoveDoesNothing() {
        var s = SnapSession()
        s.mouseDown(window: win, conditions: SnapConditions())
        #expect(s.mouseUp(cursor: CGPoint(x: 10, y: 500), suppressed: false, screens: screens) == .abort(.notMoved))
    }

    @Test func noZoneNoSnap() {
        var s = activeSession()
        // Inside the menu bar strip: on the screen but outside the reference area.
        #expect(s.mouseUp(cursor: CGPoint(x: 10, y: 10), suppressed: false, screens: screens) == .abort(.noZone))
        var s2 = activeSession()
        #expect(s2.mouseUp(cursor: CGPoint(x: -50, y: 10), suppressed: false, screens: screens) == .abort(.noScreen))
    }

    @Test func sizeNotSettable() {
        var w = win; w.sizeSettable = false
        var s = activeSession(w)
        guard case .snap(_, let applySize, _) = s.mouseUp(cursor: CGPoint(x: 10, y: 500), suppressed: false, screens: screens) else {
            Issue.record("expected snap"); return
        }
        #expect(applySize == false)
    }

    @Test func mouseUpWithoutMouseDown() {
        var s = SnapSession()
        #expect(s.mouseUp(cursor: .zero, suppressed: false, screens: screens) == .abort(.unexpectedEvent))
    }

    @Test func lostMouseUpRecoversOnNextMouseDown() {
        var s = activeSession()
        s.mouseDown(window: nil, conditions: SnapConditions())
        #expect(s.state == .cancelled(.noWindow))
    }
}
