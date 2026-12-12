import AppKit
import ApplicationServices
import CoreFoundation
import Foundation

private struct WindowTarget {
    let appName: String
    let title: String
    let pid: pid_t
    let windowIndex: Int
    let element: AXUIElement
}

@main
struct WindowMoveTestMain {
    static func main() {
        let application = NSApplication.shared
        application.setActivationPolicy(.regular)
        let delegate = WindowMoveTestAppDelegate()
        application.delegate = delegate
        application.run()
    }
}

final class WindowMoveTestAppDelegate: NSObject, NSApplicationDelegate {
    private var mainWindow: NSWindow!
    private var windowPicker: NSPopUpButton!
    private var xField: NSTextField!
    private var yField: NSTextField!
    private var widthField: NSTextField!
    private var heightField: NSTextField!
    private var statusLabel: NSTextField!
    private var targets: [WindowTarget] = []

    func applicationDidFinishLaunching(_ notification: Notification) {
        buildInterface()
        checkAccessibilityPermission(showPrompt: false)
    }

    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool {
        return true
    }

    private func buildInterface() {
        let contentView = NSView()

        mainWindow = NSWindow(
            contentRect: NSRect(x: 0, y: 0, width: 680, height: 390),
            styleMask: [.titled, .closable, .miniaturizable, .resizable],
            backing: .buffered,
            defer: false
        )
        mainWindow.title = "Window Move Test"
        mainWindow.center()
        mainWindow.contentView = contentView

        let titleLabel = NSTextField(labelWithString: "Window Move Test")
        titleLabel.font = .systemFont(ofSize: 23, weight: .semibold)

        let descriptionLabel = NSTextField(wrappingLabelWithString: "Kleine Test-App: Wähle ein Fenster einer anderen App aus und ändere dessen Position und Größe über die macOS Accessibility API.")
        descriptionLabel.font = .systemFont(ofSize: 13)
        descriptionLabel.textColor = .secondaryLabelColor

        let permissionButton = makeButton("Bedienungshilfen prüfen", action: #selector(permissionButtonPressed))
        let settingsButton = makeButton("Einstellungen öffnen", action: #selector(settingsButtonPressed))
        let permissionRow = makeRow([permissionButton, settingsButton])

        let refreshButton = makeButton("Fensterliste aktualisieren", action: #selector(refreshButtonPressed))
        windowPicker = NSPopUpButton(frame: .zero, pullsDown: false)
        windowPicker.widthAnchor.constraint(greaterThanOrEqualToConstant: 420).isActive = true
        let pickerRow = makeRow([refreshButton, windowPicker])

        xField = makeNumberField("100")
        yField = makeNumberField("100")
        widthField = makeNumberField("900")
        heightField = makeNumberField("600")

        let geometryRow = makeRow([
            makeFieldGroup(label: "X", field: xField),
            makeFieldGroup(label: "Y", field: yField),
            makeFieldGroup(label: "Breite", field: widthField),
            makeFieldGroup(label: "Höhe", field: heightField)
        ])

        let loadButton = makeButton("Aktuelle Geometrie laden", action: #selector(loadGeometryButtonPressed))
        let applyButton = makeButton("Position und Größe anwenden", action: #selector(applyButtonPressed))
        let actionRow = makeRow([loadButton, applyButton])

        statusLabel = NSTextField(wrappingLabelWithString: "Status: Noch keine Fenster geladen.")
        statusLabel.font = .systemFont(ofSize: 12)
        statusLabel.textColor = .secondaryLabelColor
        statusLabel.maximumNumberOfLines = 3

        let footnote = NSTextField(wrappingLabelWithString: "Koordinaten in macOS-Punkten (Points). X/Y sind globale Bildschirmkoordinaten. Fensteränderungen werden nur beim Klick auf Anwenden ausgeführt.")
        footnote.font = .systemFont(ofSize: 11)
        footnote.textColor = .tertiaryLabelColor

        let stack = NSStackView(views: [
            titleLabel,
            descriptionLabel,
            permissionRow,
            pickerRow,
            geometryRow,
            actionRow,
            statusLabel,
            footnote
        ])
        stack.orientation = .vertical
        stack.alignment = .width
        stack.distribution = .gravityAreas
        stack.spacing = 13
        stack.translatesAutoresizingMaskIntoConstraints = false

        contentView.addSubview(stack)
        NSLayoutConstraint.activate([
            stack.leadingAnchor.constraint(equalTo: contentView.leadingAnchor, constant: 22),
            stack.trailingAnchor.constraint(equalTo: contentView.trailingAnchor, constant: -22),
            stack.topAnchor.constraint(equalTo: contentView.topAnchor, constant: 22),
            stack.bottomAnchor.constraint(lessThanOrEqualTo: contentView.bottomAnchor, constant: -22)
        ])

        mainWindow.makeKeyAndOrderFront(nil)
        NSApp.activate(ignoringOtherApps: true)
    }

    private func makeButton(_ title: String, action: Selector) -> NSButton {
        let button = NSButton(title: title, target: self, action: action)
        button.bezelStyle = .rounded
        return button
    }

    private func makeNumberField(_ value: String) -> NSTextField {
        let field = NSTextField(string: value)
        field.alignment = .right
        field.widthAnchor.constraint(equalToConstant: 72).isActive = true
        return field
    }

    private func makeFieldGroup(label: String, field: NSTextField) -> NSStackView {
        let textLabel = NSTextField(labelWithString: label)
        textLabel.widthAnchor.constraint(equalToConstant: 48).isActive = true
        let group = makeRow([textLabel, field])
        group.spacing = 5
        return group
    }

    private func makeRow(_ views: [NSView]) -> NSStackView {
        let row = NSStackView(views: views)
        row.orientation = .horizontal
        row.alignment = .centerY
        row.distribution = .fill
        row.spacing = 8
        return row
    }

    @objc private func permissionButtonPressed() {
        let trusted = checkAccessibilityPermission(showPrompt: true)
        if trusted {
            setStatus("Accessibility-Berechtigung ist aktiv. Du kannst jetzt die Fensterliste aktualisieren.")
        } else {
            setStatus("Bitte Window Move Test unter Systemeinstellungen → Datenschutz & Sicherheit → Bedienungshilfen erlauben. Danach die App schließen und erneut öffnen.")
        }
    }

    @objc private func settingsButtonPressed() {
        openAccessibilitySettings()
    }

    @objc private func refreshButtonPressed() {
        guard AXIsProcessTrusted() else {
            setStatus("Keine Accessibility-Berechtigung. Klicke zuerst auf „Bedienungshilfen prüfen“ und erlaube die App in den Systemeinstellungen.")
            return
        }

        targets = discoverWindows()
        windowPicker.removeAllItems()

        for target in targets {
            let safeTitle = target.title.isEmpty ? "Fenster ohne Titel" : target.title
            let label = "\(target.appName) — \(safeTitle) (PID \(target.pid), Fenster \(target.windowIndex + 1))"
            windowPicker.addItem(withTitle: label)
        }

        if targets.isEmpty {
            windowPicker.addItem(withTitle: "Keine unterstützten Fenster gefunden")
            windowPicker.isEnabled = false
            setStatus("Keine Fenster gefunden. Öffne z. B. Finder, Safari oder Notizen mit einem normalen Fenster und aktualisiere erneut.")
        } else {
            windowPicker.isEnabled = true
            setStatus("\(targets.count) Fenster gefunden. Wähle ein Fenster aus und lade zunächst seine aktuelle Geometrie.")
        }
    }

    @objc private func loadGeometryButtonPressed() {
        guard let target = selectedTarget() else {
            setStatus("Bitte zuerst ein Fenster auswählen.")
            return
        }

        guard let position = readPoint(from: target.element, attribute: kAXPositionAttribute as CFString),
              let size = readSize(from: target.element, attribute: kAXSizeAttribute as CFString) else {
            setStatus("Position oder Größe konnte nicht gelesen werden. Dieses Fenster stellt möglicherweise nicht alle Accessibility-Attribute bereit.")
            return
        }

        xField.stringValue = String(format: "%.0f", position.x)
        yField.stringValue = String(format: "%.0f", position.y)
        widthField.stringValue = String(format: "%.0f", size.width)
        heightField.stringValue = String(format: "%.0f", size.height)
        setStatus("Aktuelle Geometrie geladen: X \(xField.stringValue), Y \(yField.stringValue), \(widthField.stringValue) × \(heightField.stringValue) Points.")
    }

    @objc private func applyButtonPressed() {
        guard let target = selectedTarget() else {
            setStatus("Bitte zuerst ein Fenster auswählen.")
            return
        }

        guard let x = Double(xField.stringValue),
              let y = Double(yField.stringValue),
              let width = Double(widthField.stringValue),
              let height = Double(heightField.stringValue),
              width > 0, height > 0 else {
            setStatus("Ungültige Eingabe. X/Y müssen Zahlen sein; Breite und Höhe müssen größer als 0 sein.")
            return
        }

        var point = CGPoint(x: x, y: y)
        var size = CGSize(width: width, height: height)

        guard let positionValue = AXValueCreate(.cgPoint, &point),
              let sizeValue = AXValueCreate(.cgSize, &size) else {
            setStatus("Die Accessibility-Werte konnten nicht erstellt werden.")
            return
        }

        // Size first, then position, so the final top-left position is predictable.
        let sizeResult = AXUIElementSetAttributeValue(
            target.element,
            kAXSizeAttribute as CFString,
            sizeValue
        )
        let positionResult = AXUIElementSetAttributeValue(
            target.element,
            kAXPositionAttribute as CFString,
            positionValue
        )

        if sizeResult == .success && positionResult == .success {
            setStatus("Befehle erfolgreich gesendet. Ziel: \(target.appName) — \(target.title). Falls sich das Fenster nicht sichtbar ändert, unterstützt oder akzeptiert die Ziel-App möglicherweise eines der Attribute nicht.")
        } else {
            setStatus("Nicht vollständig erfolgreich. Größe: \(sizeResult); Position: \(positionResult). Manche Apps erlauben das Ändern dieser Attribute nicht.")
        }
    }

    private func selectedTarget() -> WindowTarget? {
        let index = windowPicker.indexOfSelectedItem
        guard index >= 0, index < targets.count else { return nil }
        return targets[index]
    }

    private func discoverWindows() -> [WindowTarget] {
        let ownPID = ProcessInfo.processInfo.processIdentifier
        let applications = NSWorkspace.shared.runningApplications
            .filter { $0.activationPolicy == .regular && $0.processIdentifier != ownPID }
            .sorted { ($0.localizedName ?? "") < ($1.localizedName ?? "") }

        var results: [WindowTarget] = []

        for application in applications {
            let pid = application.processIdentifier
            let appElement = AXUIElementCreateApplication(pid)
            var rawWindows: CFTypeRef?
            let error = AXUIElementCopyAttributeValue(
                appElement,
                kAXWindowsAttribute as CFString,
                &rawWindows
            )
            guard error == .success, let windows = rawWindows as? [AXUIElement] else {
                continue
            }

            for (index, windowElement) in windows.enumerated() {
                var rawTitle: CFTypeRef?
                _ = AXUIElementCopyAttributeValue(
                    windowElement,
                    kAXTitleAttribute as CFString,
                    &rawTitle
                )
                let title = rawTitle as? String ?? ""

                results.append(WindowTarget(
                    appName: application.localizedName ?? "Unbekannte App",
                    title: title,
                    pid: pid,
                    windowIndex: index,
                    element: windowElement
                ))
            }
        }

        return results
    }

    private func readPoint(from element: AXUIElement, attribute: CFString) -> CGPoint? {
        var rawValue: CFTypeRef?
        guard AXUIElementCopyAttributeValue(element, attribute, &rawValue) == .success,
              let rawValue,
              CFGetTypeID(rawValue) == AXValueGetTypeID() else {
            return nil
        }

        // AXValue is a Core Foundation type. Check its runtime type before bridging.
        let axValue = unsafeBitCast(rawValue, to: AXValue.self)
        var point = CGPoint.zero
        guard AXValueGetValue(axValue, .cgPoint, &point) else { return nil }
        return point
    }

    private func readSize(from element: AXUIElement, attribute: CFString) -> CGSize? {
        var rawValue: CFTypeRef?
        guard AXUIElementCopyAttributeValue(element, attribute, &rawValue) == .success,
              let rawValue,
              CFGetTypeID(rawValue) == AXValueGetTypeID() else {
            return nil
        }

        // AXValue is a Core Foundation type. Check its runtime type before bridging.
        let axValue = unsafeBitCast(rawValue, to: AXValue.self)
        var size = CGSize.zero
        guard AXValueGetValue(axValue, .cgSize, &size) else { return nil }
        return size
    }

    @discardableResult
    private func checkAccessibilityPermission(showPrompt: Bool) -> Bool {
        if showPrompt {
            let promptKey = kAXTrustedCheckOptionPrompt.takeUnretainedValue() as String
            let options = [promptKey: true] as CFDictionary
            return AXIsProcessTrustedWithOptions(options)
        }
        return AXIsProcessTrusted()
    }

    private func openAccessibilitySettings() {
        guard let url = URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_Accessibility") else {
            return
        }
        NSWorkspace.shared.open(url)
    }

    private func setStatus(_ message: String) {
        statusLabel.stringValue = "Status: " + message
    }
}
