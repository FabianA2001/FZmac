import Testing
@testable import FZCore

@Suite struct ZoneEditingTests {
    @Test func rectFromDragClampsAndNormalizes() {
        let r = ZoneEditing.rect(from: (0.8, 0.9), to: (1.2, -0.1))
        #expect(r == NormRect(x: 0.8, y: 0, width: 0.19999999999999996, height: 0.9))
    }

    @Test func moveStaysInside() {
        let r = ZoneEditing.move(NormRect(x: 0.6, y: 0.1, width: 0.5, height: 0.5), dx: 0.3, dy: -0.5)
        #expect(r.maxX <= 1 && r.minY == 0 && r.width == 0.5)
    }

    @Test func resizeRespectsMinSize() {
        let r = ZoneEditing.resize(NormRect(x: 0.2, y: 0.2, width: 0.3, height: 0.3), edges: [.left, .top], to: (0.9, -1))
        #expect(abs(r.width - ZoneEditing.minSize) < 1e-9)
        #expect(r.minY == 0)
    }

    @Test func edgeSnappingOnMove() {
        let other = NormRect(x: 0, y: 0, width: 0.5, height: 1)
        let r = ZoneEditing.snapMoved(NormRect(x: 0.51, y: 0.005, width: 0.3, height: 0.5), others: [other],
                                      thresholdX: 0.02, thresholdY: 0.02)
        #expect(r.x == 0.5 && r.y == 0)
    }

    @Test func edgeSnappingOnResize() {
        let r = ZoneEditing.snapEdges(NormRect(x: 0.1, y: 0.1, width: 0.885, height: 0.5), edges: [.right],
                                      others: [], thresholdX: 0.02, thresholdY: 0.02)
        #expect(r.maxX == 1)
        #expect(r.minX == 0.1)
    }

    @Test func numericInputClamps() {
        let r = NormRect(x: 0.5, y: 0, width: 0.5, height: 1)
        #expect(ZoneEditing.setPercent(r, field: .width, percent: 80).width == 0.5)
        #expect(ZoneEditing.setPercent(r, field: .x, percent: 25).x == 0.25)
        #expect(ZoneEditing.setPercent(r, field: .height, percent: 0).height == ZoneEditing.minSize)
        #expect(ZoneEditing.setPercent(r, field: .y, percent: .nan) == r)
    }

    @Test func zOrder() {
        let z = Templates.make(.threeColumns)
        #expect(ZoneEditing.bringToFront(z, id: z[0].id).last?.id == z[0].id)
        #expect(ZoneEditing.sendToBack(z, id: z[2].id).first?.id == z[2].id)
        #expect(ZoneEditing.bringToFront(z, id: "missing") == z)
    }
}

@Suite struct TemplatesTests {
    @Test(arguments: Templates.Kind.allCases)
    func templatesAreValidAndCoverScreen(kind: Templates.Kind) {
        let zones = Templates.make(kind)
        let c = Config(settings: Settings(defaultProfileId: "p"), profiles: [Profile(id: "p", name: "P", zones: zones)])
        #expect(ConfigValidator.validate(c).isEmpty)
        let area = zones.reduce(0) { $0 + $1.width * $1.height }
        #expect(abs(area - 1) < 1e-9)
    }
}
