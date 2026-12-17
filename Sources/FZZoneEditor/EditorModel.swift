import AppKit
import Combine
import FZCore
import FZPlatform

/// Editor state. Every mutation goes through FZCore operations so the config stays valid.
final class EditorModel: ObservableObject {
    @Published var config: Config
    @Published private(set) var savedConfig: Config?
    @Published var selectedProfileId: String
    @Published var selectedZoneId: String?
    @Published var previewDisplayIndex: Int?
    @Published private(set) var displays: [DisplayDescriptor] = []
    @Published var statusMessage = ""
    /// True while waiting for the canvas click that places the selected zone's activation circle (R-F2-7).
    @Published var placingActivation = false

    /// The file on disk was broken; back it up before the first save (R-ED-9).
    private var backupBeforeSave: String?

    init() {
        var initial = Config.makeDefault()
        var saved: Config?
        switch ConfigFile.load() {
        case .missing:
            statusMessage = "No configuration file yet – a default layout was created. Save to write \(ConfigFile.url.path)."
        case .loaded(let c, let migrated):
            initial = c
            saved = migrated ? nil : c
            if migrated { backupBeforeSave = "pre-migration-backup" }
        case .failed(let e):
            let alert = NSAlert()
            alert.messageText = "The configuration file is invalid"
            alert.informativeText = (e.messages.prefix(10) + (e.messages.count > 10 ? ["…"] : [])).joined(separator: "\n")
                + "\n\nFile: \(ConfigFile.url.path)\n\nYou can start with a new configuration. The broken file is kept and backed up before anything is written."
            alert.addButton(withTitle: "Start with New Configuration")
            alert.addButton(withTitle: "Quit")
            if alert.runModalWithoutAnimation() != .alertFirstButtonReturn { exit(0) }
            backupBeforeSave = "broken"
            statusMessage = "Started with a new configuration. The invalid file will be backed up on save."
        }
        config = initial
        savedConfig = saved
        selectedProfileId = initial.settings.defaultProfileId
        refreshDisplays()
    }

    var isDirty: Bool { config != savedConfig }

    /// Called when the user chose to quit without saving (or after saving).
    func markCleanForQuit() { savedConfig = config }

    // MARK: Displays

    func refreshDisplays() {
        displays = DisplayProvider.currentDisplays()
        if let i = previewDisplayIndex, i >= displays.count { previewDisplayIndex = nil }
        if previewDisplayIndex == nil { previewDisplayIndex = displayIndexUsing(profileId: selectedProfileId) }
    }

    var resolved: [ResolvedDisplay?] { ProfileResolver.resolve(displays: displays, config: config) }
    var identities: [MonitorIdentity.Identity] { MonitorIdentity.identities(for: displays) }
    var disconnectedAssignmentIndexes: [Int] { ProfileResolver.disconnectedAssignments(displays: displays, config: config) }

    func displayIndexUsing(profileId: String) -> Int? {
        resolved.firstIndex { $0?.profile.id == profileId }
    }

    /// Profile id explicitly assigned to a connected display, or nil when it uses the default.
    func explicitProfileId(displayIndex i: Int) -> String? {
        guard let r = resolved[i], r.source != .defaultProfile else { return nil }
        return r.profile.id
    }

    func assign(displayIndex i: Int, profileId: String?) {
        let d = displays[i]
        let key = identities[i].key
        if let r = resolved[i], let idx = r.assignmentIndex {
            config.monitors.remove(at: idx)
        }
        config.monitors.removeAll { $0.key == key }
        guard let profileId else { return }
        config.monitors.append(MonitorAssignment(key: key, displayName: d.name, vendorId: d.vendorId, modelId: d.modelId,
                                                 serialNumber: d.serialNumber, uuid: d.uuid.isEmpty ? nil : d.uuid,
                                                 profileId: profileId))
    }

    func setAssignmentProfile(index: Int, profileId: String) {
        guard config.monitors.indices.contains(index) else { return }
        config.monitors[index].profileId = profileId
    }

    func removeAssignment(index: Int) {
        guard config.monitors.indices.contains(index) else { return }
        config.monitors.remove(at: index)
    }

    /// Aspect ratio (width/height) of the canvas: preview display's reference area, else the orientation.
    var canvasAspect: Double {
        if let i = previewDisplayIndex, displays.indices.contains(i) {
            let r = displays[i].referenceArea
            if r.height > 0 { return Double(r.width / r.height) }
        }
        return selectedProfile?.orientation == .portrait ? 10.0 / 16.0 : 16.0 / 10.0
    }

    // MARK: Profiles

    var selectedProfileIndex: Int? { config.profiles.firstIndex { $0.id == selectedProfileId } }
    var selectedProfile: Profile? { selectedProfileIndex.map { config.profiles[$0] } }

    func selectProfile(_ id: String) {
        selectedProfileId = id
        selectedZoneId = nil
        placingActivation = false
        previewDisplayIndex = displayIndexUsing(profileId: id)
    }

    func addProfile() {
        var n = config.profiles.count + 1
        while config.profiles.contains(where: { $0.name == "Profile \(n)" }) { n += 1 }
        let p = Profile(name: "Profile \(n)", orientation: .landscape, zones: Templates.make(.twoColumns))
        config.profiles.append(p)
        selectProfile(p.id)
    }

    func duplicateSelectedProfile() {
        guard let p = selectedProfile else { return }
        let copy = Profile(name: p.name + " Copy", orientation: p.orientation,
                           zones: p.zones.map { Zone(name: $0.name, rect: $0.rect, activationPoint: $0.activationPoint) })
        config.profiles.append(copy)
        selectProfile(copy.id)
    }

    /// The default profile cannot be deleted (there must always be exactly one default).
    func deleteSelectedProfile() {
        guard let i = selectedProfileIndex, config.profiles[i].id != config.settings.defaultProfileId else { return }
        let id = config.profiles[i].id
        let affected = config.monitors.filter { $0.profileId == id }.count
        if affected > 0 {
            let alert = NSAlert()
            alert.messageText = "Delete profile “\(config.profiles[i].name)”?"
            alert.informativeText = "\(affected) monitor assignment(s) use this profile. Those monitors will use the default profile."
            alert.addButton(withTitle: "Delete")
            alert.addButton(withTitle: "Cancel")
            if alert.runModalWithoutAnimation() != .alertFirstButtonReturn { return }
        }
        config.monitors.removeAll { $0.profileId == id }
        config.profiles.remove(at: i)
        selectProfile(config.settings.defaultProfileId)
    }

    func setDefault(_ id: String) { config.settings.defaultProfileId = id }

    func renameSelectedProfile(_ name: String) {
        guard let i = selectedProfileIndex else { return }
        let trimmed = name.trimmingCharacters(in: .whitespaces)
        config.profiles[i].name = trimmed.isEmpty ? config.profiles[i].name : trimmed
    }

    func setOrientation(_ o: Orientation) {
        guard let i = selectedProfileIndex else { return }
        config.profiles[i].orientation = o
    }

    func applyTemplate(_ kind: Templates.Kind) {
        guard let i = selectedProfileIndex else { return }
        if !config.profiles[i].zones.isEmpty {
            let alert = NSAlert()
            alert.messageText = "Replace all zones with “\(kind.rawValue)”?"
            alert.informativeText = "The current zones of this profile will be removed."
            alert.addButton(withTitle: "Replace")
            alert.addButton(withTitle: "Cancel")
            if alert.runModalWithoutAnimation() != .alertFirstButtonReturn { return }
        }
        config.profiles[i].zones = Templates.make(kind)
        selectedZoneId = nil
        placingActivation = false
    }

    // MARK: Zones

    var zones: [Zone] { selectedProfile?.zones ?? [] }

    func selectZone(_ id: String?) {
        if id != selectedZoneId { placingActivation = false }
        selectedZoneId = id
    }

    /// "Add Zone" button (R-F1-6): default rect, topmost, selected.
    func addDefaultZone() { addZone(ZoneEditing.defaultNewZoneRect) }

    /// Size in points of the area the canvas represents; used to scale activation circles (R-F2-8).
    var referenceSize: CGSize {
        if let i = previewDisplayIndex, displays.indices.contains(i) { return displays[i].referenceArea.size }
        return selectedProfile?.orientation == .portrait ? CGSize(width: 1080, height: 1890) : CGSize(width: 1440, height: 870)
    }

    func togglePlacingActivation() {
        placingActivation = selectedZoneId != nil && !placingActivation
    }

    func setActivationPoint(zoneId: String, _ point: NormPoint?) {
        mutateZones { zs in if let i = zs.firstIndex(where: { $0.id == zoneId }) { zs[i].activationPoint = point } }
    }

    func placeActivation(at point: NormPoint) {
        guard placingActivation, let id = selectedZoneId else { return }
        setActivationPoint(zoneId: id, point)
        placingActivation = false
    }

    func removeActivation() {
        guard let id = selectedZoneId else { return }
        setActivationPoint(zoneId: id, nil)
        placingActivation = false
    }
    var selectedZone: Zone? { zones.first { $0.id == selectedZoneId } }

    private func mutateZones(_ f: (inout [Zone]) -> Void) {
        guard let i = selectedProfileIndex else { return }
        f(&config.profiles[i].zones)
    }

    func addZone(_ rect: NormRect) {
        let n = zones.count + 1
        let z = Zone(name: "Zone \(n)", rect: rect)
        mutateZones { $0.append(z) } // new zones are topmost
        selectedZoneId = z.id
    }

    func updateZone(id: String, rect: NormRect) {
        mutateZones { zs in if let i = zs.firstIndex(where: { $0.id == id }) { zs[i].rect = rect } }
    }

    func renameSelectedZone(_ name: String) {
        guard let id = selectedZoneId else { return }
        mutateZones { zs in if let i = zs.firstIndex(where: { $0.id == id }) { zs[i].name = name } }
    }

    func setPercent(_ field: ZoneEditing.Field, _ value: Double) {
        guard let z = selectedZone else { return }
        updateZone(id: z.id, rect: ZoneEditing.setPercent(z.rect, field: field, percent: value))
    }

    func deleteSelectedZone() {
        guard let id = selectedZoneId else { return }
        mutateZones { $0.removeAll { $0.id == id } }
        selectedZoneId = nil
        placingActivation = false
    }

    func bringToFront() { if let id = selectedZoneId { mutateZones { $0 = ZoneEditing.bringToFront($0, id: id) } } }
    func sendToBack() { if let id = selectedZoneId { mutateZones { $0 = ZoneEditing.sendToBack($0, id: id) } } }

    // MARK: File operations

    @discardableResult
    func save() -> Bool {
        do {
            if let suffix = backupBeforeSave, FileManager.default.fileExists(atPath: ConfigFile.url.path) {
                let b = try ConfigFile.backup(suffix: suffix)
                statusMessage = "Backed up previous file to \(b.lastPathComponent). "
            } else {
                statusMessage = ""
            }
            try ConfigFile.save(config)
            backupBeforeSave = nil
            savedConfig = config
            statusMessage += "Saved. Use “Reload Configuration” in FZ Window Manager to apply."
            return true
        } catch {
            showError("Could not save", error)
            return false
        }
    }

    func revert() {
        guard let saved = savedConfig else { return }
        config = saved
        selectProfile(config.profiles.contains { $0.id == selectedProfileId } ? selectedProfileId : config.settings.defaultProfileId)
        statusMessage = "Reverted to the saved configuration."
    }

    func importConfig() {
        let panel = NSOpenPanel()
        panel.allowedContentTypes = [.json]
        panel.animationBehavior = .none
        guard panel.runModal() == .OK, let url = panel.url else { return }
        do {
            let data = try Data(contentsOf: url)
            let result = try ConfigCodec.decode(data)
            config = result.config
            selectProfile(config.settings.defaultProfileId)
            statusMessage = "Imported \(url.lastPathComponent). Check the monitor assignments, then save."
        } catch let e as ConfigError {
            let alert = NSAlert()
            alert.messageText = "Cannot import \(url.lastPathComponent)"
            alert.informativeText = e.messages.prefix(10).joined(separator: "\n")
            alert.runModalWithoutAnimation()
        } catch {
            showError("Cannot import", error)
        }
    }

    func exportConfig() {
        let panel = NSSavePanel()
        panel.allowedContentTypes = [.json]
        panel.nameFieldStringValue = "fzmac-config.json"
        panel.animationBehavior = .none
        guard panel.runModal() == .OK, let url = panel.url else { return }
        do {
            try ConfigCodec.encode(config).write(to: url, options: .atomic)
            statusMessage = "Exported to \(url.path)."
        } catch {
            showError("Cannot export", error)
        }
    }

    private func showError(_ title: String, _ error: Error) {
        let alert = NSAlert()
        alert.messageText = title
        alert.informativeText = (error as? ConfigError)?.description ?? error.localizedDescription
        alert.runModalWithoutAnimation()
    }
}
