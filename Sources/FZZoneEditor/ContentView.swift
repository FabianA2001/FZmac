import FZCore
import FZPlatform
import SwiftUI

/// Main editor layout: sidebar (profiles, monitors) | canvas | inspector. No animations (R-NF-2).
struct ContentView: View {
    @ObservedObject var model: EditorModel

    var body: some View {
        VStack(spacing: 0) {
            toolbar
            Divider()
            HStack(spacing: 0) {
                Sidebar(model: model).frame(width: 280)
                Divider()
                ZoneCanvas(model: model).frame(minWidth: 420, minHeight: 360)
                Divider()
                Inspector(model: model).frame(width: 250)
            }
            Divider()
            HStack {
                Text(model.statusMessage).font(.caption).foregroundStyle(.secondary).lineLimit(2)
                Spacer()
                Text(ConfigFileLabel.path).font(.caption).foregroundStyle(.tertiary)
            }
            .padding(.horizontal, 10).padding(.vertical, 5)
        }
        .transaction { t in
            t.animation = nil
            t.disablesAnimations = true
        }
    }

    private var toolbar: some View {
        HStack(spacing: 8) {
            Button("Save") { model.save() }.keyboardShortcut("s").disabled(!model.isDirty)
            Button("Revert") { model.revert() }.disabled(!model.isDirty || model.savedConfig == nil)
            Divider().frame(height: 18)
            Button("Import…") { model.importConfig() }
            Button("Export…") { model.exportConfig() }
            Divider().frame(height: 18)
            Button("Refresh Monitors") { model.refreshDisplays() }
            Spacer()
            if model.isDirty { Text("Unsaved changes").font(.caption).foregroundStyle(.orange) }
        }
        .padding(8)
    }
}

enum ConfigFileLabel {
    static var path: String { (ConfigFile.url.path as NSString).abbreviatingWithTildeInPath }
}

// MARK: - Sidebar

struct Sidebar: View {
    @ObservedObject var model: EditorModel

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                profilesSection
                Divider()
                monitorsSection
            }
            .padding(10)
        }
    }

    private var profilesSection: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text("Profiles").font(.headline)
            ForEach(model.config.profiles) { p in
                let selected = p.id == model.selectedProfileId
                HStack {
                    Image(systemName: p.orientation == .portrait ? "rectangle.portrait" : "rectangle")
                    Text(p.name).lineLimit(1)
                    Spacer()
                    if p.id == model.config.settings.defaultProfileId {
                        Text("Default").font(.caption2).padding(.horizontal, 5).padding(.vertical, 1)
                            .background(Color.accentColor.opacity(0.25)).clipShape(RoundedRectangle(cornerRadius: 4))
                    }
                    Text("\(p.zones.count)").font(.caption).foregroundStyle(.secondary)
                }
                .padding(.horizontal, 6).padding(.vertical, 4)
                .background(selected ? Color.accentColor.opacity(0.2) : Color.clear)
                .clipShape(RoundedRectangle(cornerRadius: 5))
                .contentShape(Rectangle())
                .onTapGesture { model.selectProfile(p.id) }
            }
            HStack {
                Button("Add") { model.addProfile() }
                Button("Duplicate") { model.duplicateSelectedProfile() }
                Button("Delete") { model.deleteSelectedProfile() }
                    .disabled(model.selectedProfileId == model.config.settings.defaultProfileId)
            }
            .controlSize(.small)
        }
    }

    private func profilePicker(selection: Binding<String>, includeDefault: Bool) -> some View {
        Picker("", selection: selection) {
            if includeDefault {
                Text("Default profile (\(model.config.defaultProfile?.name ?? "?"))").tag("")
                Divider()
            }
            ForEach(model.config.profiles) { p in Text(p.name).tag(p.id) }
        }
        .labelsHidden()
        .controlSize(.small)
    }

    private var monitorsSection: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Connected Monitors").font(.headline)
            let resolved = model.resolved
            let ids = model.identities
            ForEach(Array(model.displays.enumerated()), id: \.offset) { i, d in
                VStack(alignment: .leading, spacing: 3) {
                    HStack {
                        Image(systemName: "display")
                        Text(d.name).fontWeight(model.previewDisplayIndex == i ? .semibold : .regular).lineLimit(1)
                        Spacer()
                        Button("Preview") { model.previewDisplayIndex = i }.controlSize(.mini)
                            .disabled(model.previewDisplayIndex == i)
                    }
                    Text("\(Int(d.frame.width))×\(Int(d.frame.height)) pt · \(d.orientation.rawValue)\(d.rotation != 0 ? " · rotated \(Int(d.rotation))°" : "")")
                        .font(.caption).foregroundStyle(.secondary)
                    profilePicker(selection: Binding(
                        get: { model.explicitProfileId(displayIndex: i) ?? "" },
                        set: { model.assign(displayIndex: i, profileId: $0.isEmpty ? nil : $0) }), includeDefault: true)
                    if ids.indices.contains(i), ids[i].kind == .uuid {
                        Warning(text: "No unique serial number – identified by display UUID only. If it is not recognized later, assign it again here.")
                    }
                    if let r = resolved[i], r.profile.orientation != d.orientation {
                        Warning(text: "Profile “\(r.profile.name)” is \(r.profile.orientation.rawValue), this monitor is \(d.orientation.rawValue). Zones are stretched.")
                    }
                }
                .padding(6)
                .background(Color.secondary.opacity(0.08))
                .clipShape(RoundedRectangle(cornerRadius: 6))
            }
            let disconnected = model.disconnectedAssignmentIndexes
            if !disconnected.isEmpty {
                Text("Known Monitors (not connected)").font(.headline).padding(.top, 6)
                ForEach(disconnected, id: \.self) { idx in
                    let m = model.config.monitors[idx]
                    VStack(alignment: .leading, spacing: 3) {
                        Text(m.displayName ?? "Unknown monitor").lineLimit(1)
                        Text(m.key).font(.caption2).foregroundStyle(.secondary).lineLimit(1).truncationMode(.middle)
                        HStack {
                            profilePicker(selection: Binding(
                                get: { m.profileId },
                                set: { model.setAssignmentProfile(index: idx, profileId: $0) }), includeDefault: false)
                            Button("Remove") { model.removeAssignment(index: idx) }.controlSize(.small)
                        }
                    }
                    .padding(6)
                    .background(Color.secondary.opacity(0.05))
                    .clipShape(RoundedRectangle(cornerRadius: 6))
                }
            }
        }
    }
}

struct Warning: View {
    let text: String
    var body: some View {
        HStack(alignment: .top, spacing: 4) {
            Image(systemName: "exclamationmark.triangle.fill").foregroundStyle(.yellow)
            Text(text).font(.caption).fixedSize(horizontal: false, vertical: true)
        }
    }
}

// MARK: - Inspector

struct Inspector: View {
    @ObservedObject var model: EditorModel

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 12) {
                if let p = model.selectedProfile {
                    Text("Profile").font(.headline)
                    TextField("Name", text: Binding(get: { p.name }, set: { model.renameSelectedProfile($0) }))
                    Picker("Orientation", selection: Binding(get: { p.orientation }, set: { model.setOrientation($0) })) {
                        ForEach(Orientation.allCases, id: \.self) { Text($0.rawValue.capitalized).tag($0) }
                    }
                    Button("Set as Default Profile") { model.setDefault(p.id) }
                        .disabled(p.id == model.config.settings.defaultProfileId)
                    Menu("Apply Template") {
                        ForEach(Templates.Kind.allCases, id: \.self) { k in Button(k.rawValue) { model.applyTemplate(k) } }
                    }
                    Text("Drag on empty space to draw a zone. Drag a zone to move it, use its handles to resize. Edges snap to other zones and the screen edge. Later zones are on top and win where zones overlap.")
                        .font(.caption).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
                    Divider()
                }
                ZoneList(model: model)
                Divider()
                if let z = model.selectedZone {
                    Text("Zone").font(.headline)
                    TextField("Name", text: Binding(get: { z.name }, set: { model.renameSelectedZone($0) }))
                    PercentField(label: "X", value: z.x * 100) { model.setPercent(.x, $0) }
                    PercentField(label: "Y", value: z.y * 100) { model.setPercent(.y, $0) }
                    PercentField(label: "Width", value: z.width * 100) { model.setPercent(.width, $0) }
                    PercentField(label: "Height", value: z.height * 100) { model.setPercent(.height, $0) }
                    HStack {
                        Button("Bring to Front") { model.bringToFront() }
                        Button("Send to Back") { model.sendToBack() }
                    }
                    .controlSize(.small)
                    activationControls(z)
                    Button("Delete Zone", role: .destructive) { model.deleteSelectedZone() }
                } else {
                    Text("No zone selected").foregroundStyle(.secondary)
                }
            }
            .padding(10)
        }
    }
}

extension Inspector {
    /// Activation circle controls (R-F2-7): the circle exists only after it is placed actively.
    @ViewBuilder
    func activationControls(_ z: Zone) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text("Activation Circle").font(.subheadline).fontWeight(.semibold)
            if model.placingActivation {
                Text("Click in the preview to place the circle (Esc cancels).")
                    .font(.caption).foregroundStyle(.orange).fixedSize(horizontal: false, vertical: true)
                Button("Cancel Placement") { model.placingActivation = false }.controlSize(.small)
            } else if let a = z.activationPoint {
                Text(String(format: "At %.1f%%, %.1f%% – dragging onto it selects this zone, even if other zones cover it.",
                            a.x * 100, a.y * 100))
                    .font(.caption).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
                HStack {
                    Button("Move…") { model.togglePlacingActivation() }
                    Button("Remove") { model.removeActivation() }
                }
                .controlSize(.small)
            } else {
                Text("Optional. Use it to reach zones that are covered by other zones.")
                    .font(.caption).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
                Button("Place Activation Circle") { model.togglePlacingActivation() }.controlSize(.small)
            }
        }
    }
}

/// All zones of the profile shown in the preview, topmost first (F1).
struct ZoneList: View {
    @ObservedObject var model: EditorModel

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack {
                Text("Zones").font(.headline)
                Spacer()
                Button("Add Zone") { model.addDefaultZone() }.controlSize(.small)
                    .disabled(model.selectedProfile == nil)
            }
            if model.zones.isEmpty {
                Text("No zones – draw one in the preview or click Add Zone")
                    .font(.caption).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
            }
            ForEach(ZoneEditing.listRows(model.zones), id: \.zone.id) { row in
                let z = row.zone
                let selected = z.id == model.selectedZoneId
                HStack(spacing: 6) {
                    Text("#\(row.number)").font(.caption.monospacedDigit()).foregroundStyle(.secondary)
                        .frame(width: 26, alignment: .leading)
                    VStack(alignment: .leading, spacing: 1) {
                        Text(z.name.isEmpty ? "Zone" : z.name).lineLimit(1)
                        Text(String(format: "%.1f, %.1f · %.1f×%.1f %%", z.x * 100, z.y * 100, z.width * 100, z.height * 100))
                            .font(.caption2.monospacedDigit()).foregroundStyle(.secondary)
                    }
                    Spacer()
                    if z.activationPoint != nil {
                        Image(systemName: "smallcircle.filled.circle").help("Has an activation circle")
                    }
                }
                .padding(.horizontal, 6).padding(.vertical, 3)
                .background(selected ? Color.accentColor.opacity(0.25) : Color.clear)
                .clipShape(RoundedRectangle(cornerRadius: 5))
                .contentShape(Rectangle())
                .onTapGesture { model.selectZone(z.id) }
            }
            if model.zones.count > 1 {
                Text("Top of the list = topmost zone.").font(.caption2).foregroundStyle(.tertiary)
            }
        }
    }
}

/// Numeric percent input, committed on Return or focus loss (R-ED-4).
struct PercentField: View {
    let label: String
    let value: Double
    let commit: (Double) -> Void
    @State private var text = ""
    @FocusState private var focused: Bool

    var body: some View {
        HStack {
            Text(label).frame(width: 50, alignment: .leading)
            TextField("", text: $text)
                .focused($focused)
                .onSubmit(apply)
                .onChange(of: focused) { _, f in if !f { apply() } }
                .multilineTextAlignment(.trailing)
            Text("%")
        }
        .onAppear { text = Self.format(value) }
        .onChange(of: value) { _, v in text = Self.format(v) }
    }

    private func apply() {
        let normalized = text.replacingOccurrences(of: ",", with: ".").trimmingCharacters(in: .whitespaces)
        if let v = Double(normalized) { commit(v) } else { text = Self.format(value) }
    }

    static func format(_ v: Double) -> String { String(format: "%.2f", v) }
}
