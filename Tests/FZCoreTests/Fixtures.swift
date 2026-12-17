import CoreGraphics
@testable import FZCore

enum Fx {
    static func display(_ id: UInt32, vendor: UInt32 = 1, model: UInt32 = 2, serial: UInt32 = 0,
                        uuid: String? = nil, frame: CGRect, menuBar: CGFloat = 0) -> DisplayDescriptor {
        let ref = CGRect(x: frame.minX, y: frame.minY + menuBar, width: frame.width, height: frame.height - menuBar)
        return DisplayDescriptor(displayID: id, name: "D\(id)", vendorId: vendor, modelId: model, serialNumber: serial,
                                 uuid: uuid ?? "UUID-\(id)", frame: frame, referenceArea: ref)
    }

    static let threeCols = Profile(id: "p3", name: "Three", zones: [
        Zone(id: "L", x: 0, y: 0, width: 1.0 / 3, height: 1),
        Zone(id: "C", x: 1.0 / 3, y: 0, width: 1.0 / 3, height: 1),
        Zone(id: "R", x: 2.0 / 3, y: 0, width: 1 - 2.0 / 3, height: 1),
    ])
    static let twoRows = Profile(id: "p2", name: "Rows", orientation: .portrait, zones: [
        Zone(id: "T", x: 0, y: 0, width: 1, height: 0.5),
        Zone(id: "B", x: 0, y: 0.5, width: 1, height: 0.5),
    ])

    static func config(monitors: [MonitorAssignment] = [], defaultId: String = "p3") -> Config {
        Config(settings: Settings(defaultProfileId: defaultId), profiles: [threeCols, twoRows], monitors: monitors)
    }

    static func resolved(_ displays: [DisplayDescriptor], _ config: Config) -> [ResolvedDisplay] {
        ProfileResolver.resolve(displays: displays, config: config).compactMap { $0 }
    }
}
