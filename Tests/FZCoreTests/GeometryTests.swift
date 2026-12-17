import CoreGraphics
import Testing
@testable import FZCore

@Suite struct CoordinateSpaceTests {
    @Test func primaryScreenConversion() {
        // Primary 1440x900. A rect at AppKit y=800 (top area) maps to CG y=0.
        let r = CoordinateSpace.toCG(CGRect(x: 0, y: 800, width: 100, height: 100), primaryHeight: 900)
        #expect(r == CGRect(x: 0, y: 0, width: 100, height: 100))
    }

    @Test func screenLeftAndAboveHasNegativeCoordinates() {
        // Secondary screen 1920x1080 placed left of and above the primary (AppKit origin -1920, 900).
        let ak = CGRect(x: -1920, y: 900, width: 1920, height: 1080)
        let cg = CoordinateSpace.toCG(ak, primaryHeight: 900)
        #expect(cg == CGRect(x: -1920, y: -1080, width: 1920, height: 1080))
        #expect(CoordinateSpace.toAppKit(cg, primaryHeight: 900) == ak)
    }

    @Test func pointConversion() {
        #expect(CoordinateSpace.toCG(CGPoint(x: 10, y: 0), primaryHeight: 900) == CGPoint(x: 10, y: 900))
    }

    @Test func referenceAreaRemovesMenuBarKeepsDock() {
        // AppKit: frame 0,0 1440x900; visibleFrame excludes menu bar (25 top) and Dock (70 bottom).
        let ref = CoordinateSpace.referenceArea(frame: CGRect(x: 0, y: 0, width: 1440, height: 900),
                                                visibleFrame: CGRect(x: 0, y: 70, width: 1440, height: 805))
        #expect(ref == CGRect(x: 0, y: 0, width: 1440, height: 875))
    }
}

@Suite struct ZoneGeometryTests {
    @Test func adjacentZonesShareEdges() {
        let area = CGRect(x: 0, y: 25, width: 1513, height: 957) // odd sizes force rounding
        let p = Fx.threeCols
        let rects = p.zones.map { ZoneGeometry.pointRect(for: $0.rect, in: area) }
        #expect(rects[0].maxX == rects[1].minX)
        #expect(rects[1].maxX == rects[2].minX)
        #expect(rects[0].minX == 0 && rects[2].maxX == 1513)
        #expect(rects.allSatisfy { $0.minY == 25 && $0.height == 957 })
    }

    @Test func negativeOriginScreen() {
        let area = CGRect(x: -1920, y: -1080, width: 1920, height: 1080)
        let r = ZoneGeometry.pointRect(for: NormRect(x: 0.5, y: 0.5, width: 0.5, height: 0.5), in: area)
        #expect(r == CGRect(x: -960, y: -540, width: 960, height: 540))
    }

    @Test func rotatedPortrait() {
        // A 1920x1080 monitor rotated 270° reports a 1080x1920 frame.
        let area = CGRect(x: 1440, y: -500, width: 1080, height: 1920)
        let top = ZoneGeometry.pointRect(for: Fx.twoRows.zones[0].rect, in: area)
        #expect(top == CGRect(x: 1440, y: -500, width: 1080, height: 960))
        #expect(Orientation.of(width: 1080, height: 1920) == .portrait)
    }

    @Test func normalizedPoint() {
        let n = ZoneGeometry.normalizedPoint(CGPoint(x: 150, y: 75), in: CGRect(x: 100, y: 50, width: 100, height: 50))
        #expect(n.x == 0.5 && n.y == 0.5)
    }
}
