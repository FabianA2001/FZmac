import AppKit
import FZCore
import FZPlatform
import ServiceManagement
import os

/// Menu-bar app (R-WM-1). Owns config, screen resolution, permission flow and the drag controller.
final class AppDelegate: NSObject, NSApplicationDelegate, NSMenuDelegate {
    private let log = Logger(subsystem: "local.fzmac.windowmanager", category: "app")
    private var statusItem: NSStatusItem!
    private let drag = DragController()
    private var permissionTimer: Timer?

    private var config: Config?
    private var configErrors: [String] = []
    private var configMissing = false
    private var screens: [ResolvedDisplay] = []
    private var paused = false
    private var trusted = false
    private var lastResult = "–"

    func applicationDidFinishLaunching(_ notification: Notification) {
        statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
        statusItem.button?.image = NSImage(systemSymbolName: "rectangle.split.3x1", accessibilityDescription: "FZ Window Manager")
        let menu = NSMenu()
        menu.delegate = self
        statusItem.menu = menu

        drag.conditions = { [weak self] in
            guard let self else { return SnapConditions(snappingEnabled: false) }
            return SnapConditions(snappingEnabled: !self.paused && self.config != nil && self.trusted,
                                  stageManagerActive: Accessibility.isStageManagerActive())
        }
        drag.onResult = { [weak self] in self?.lastResult = $0 }

        NotificationCenter.default.addObserver(self, selector: #selector(screensChanged),
                                               name: NSApplication.didChangeScreenParametersNotification, object: nil)
        reloadConfig(showErrors: true)
        checkPermission(initial: true)
    }

    // MARK: Permission (R-WM-2)

    private func checkPermission(initial: Bool) {
        trusted = Accessibility.isTrusted(prompt: false)
        if trusted {
            permissionTimer?.invalidate()
            permissionTimer = nil
            drag.start()
            return
        }
        if initial { showPermissionAlert() }
        if permissionTimer == nil {
            permissionTimer = Timer.scheduledTimer(withTimeInterval: 2, repeats: true) { [weak self] _ in
                self?.checkPermission(initial: false)
            }
        }
    }

    private func showPermissionAlert() {
        let alert = NSAlert()
        alert.messageText = "Accessibility permission required"
        var text = """
        FZ Window Manager needs the Accessibility permission to detect window drags and to move and resize windows.

        Open System Settings → Privacy & Security → Accessibility and enable "FZ Window Manager". \
        Snapping starts automatically once the permission is granted.

        Switch already on? Then the entry belongs to an earlier build. Click "Reset Entry", then enable the switch again.
        """
        if CodeSignature.isAdHoc {
            text += "\n\nThis build is ad-hoc signed, so macOS treats every rebuild as a new app. Run scripts/create-signing-identity.sh once to keep the permission across updates (see INSTALLATION.md)."
        }
        text += "\n\nOn a managed (MDM) Mac this permission may be blocked by policy; ask your IT department instead of working around it."
        alert.informativeText = text
        alert.addButton(withTitle: "Open System Settings")
        alert.addButton(withTitle: "Reset Entry…")
        alert.addButton(withTitle: "Later")
        NSApp.activate()
        switch alert.runModalWithoutAnimation() {
        case .alertFirstButtonReturn:
            // Registers the app in the list (without granting) and opens the settings page.
            _ = Accessibility.isTrusted(prompt: true)
            Accessibility.openAccessibilitySettings()
        case .alertSecondButtonReturn:
            resetPermissionEntry()
        default: break
        }
    }

    /// Removes the stale entry and lets macOS list this build fresh. The user grants it again manually.
    @objc private func resetPermissionEntry() {
        let bundleID = Bundle.main.bundleIdentifier ?? "local.fzmac.windowmanager"
        let ok = Accessibility.resetPermissionEntry(bundleID: bundleID)
        lastResult = ok ? "Accessibility entry reset – enable the switch again" : "Resetting the Accessibility entry failed"
        _ = Accessibility.isTrusted(prompt: true) // re-adds the current build to the list (switch off)
        Accessibility.openAccessibilitySettings()
        if !ok {
            let alert = NSAlert()
            alert.messageText = "Could not reset the Accessibility entry"
            alert.informativeText = "Remove “FZ Window Manager” from the list with the − button in System Settings, then add it again with +.\n\nOr run in Terminal:\ntccutil reset Accessibility \(bundleID)"
            alert.runModalWithoutAnimation()
        }
    }

    // MARK: Config and screens

    private func reloadConfig(showErrors: Bool) {
        switch ConfigFile.load() {
        case .missing:
            config = nil
            configMissing = true
            configErrors = []
        case .loaded(let c, _):
            config = c
            configMissing = false
            configErrors = []
        case .failed(let e):
            // Keep the previous config active (R-CFG-5).
            configErrors = e.messages
            log.error("config invalid: \(e.description, privacy: .public)")
            if showErrors {
                let alert = NSAlert()
                alert.messageText = config == nil ? "Configuration is invalid – snapping is disabled"
                                                  : "Configuration is invalid – the previous configuration stays active"
                alert.informativeText = (e.messages.prefix(8) + (e.messages.count > 8 ? ["…"] : [])).joined(separator: "\n")
                    + "\n\nFile: \(ConfigFile.url.path)"
                NSApp.activate()
                alert.runModalWithoutAnimation()
            }
        }
        refreshScreens()
    }

    @objc private func screensChanged() {
        drag.cancel(.displayChanged)
        refreshScreens()
    }

    private func refreshScreens() {
        drag.cancel(.displayChanged)
        if let c = config {
            screens = ProfileResolver.resolve(displays: DisplayProvider.currentDisplays(), config: c).compactMap { $0 }
            drag.suppressModifier = c.settings.suppressModifier
            drag.overlay.rebuild(screens: screens, style: c.settings.overlay)
        } else {
            screens = []
            drag.overlay.rebuild(screens: [], style: OverlayStyle())
        }
        drag.screens = screens
    }

    // MARK: Menu

    func menuNeedsUpdate(_ menu: NSMenu) {
        menu.removeAllItems()
        func info(_ title: String) {
            let item = NSMenuItem(title: title, action: nil, keyEquivalent: "")
            item.isEnabled = false
            menu.addItem(item)
        }
        info("FZ Window Manager")
        if !trusted {
            info("⚠︎ Accessibility permission missing")
        } else if paused {
            info("Snapping paused")
        } else if config == nil {
            info(configMissing ? "No configuration – open the Zone Editor" : "Snapping disabled (invalid configuration)")
        } else {
            info("Snapping active")
        }
        if !configErrors.isEmpty {
            info("⚠︎ Config error: \(configErrors[0])")
        }
        menu.addItem(.separator())
        if screens.isEmpty { info("No profile data") }
        for s in screens {
            let src = s.source == .defaultProfile ? " (default)" : ""
            let warn = s.identity.kind == .uuid ? " ⚠︎ ID by UUID" : ""
            info("\(s.display.name): \(s.profile.name)\(src)\(warn)")
        }
        menu.addItem(.separator())
        info("Last: \(lastResult)")
        info(CodeSignature.isAdHoc ? "Signature: ad-hoc (permission must be re-granted after each rebuild)"
                                   : "Signature: \(CodeSignature.signerName ?? "certificate")")
        menu.addItem(.separator())

        let pause = NSMenuItem(title: "Pause Snapping", action: #selector(togglePause), keyEquivalent: "")
        pause.state = paused ? .on : .off
        pause.target = self
        menu.addItem(pause)
        add(menu, "Reload Configuration", #selector(reloadAction))
        add(menu, "Open Zone Editor", #selector(openEditor))
        if !trusted {
            add(menu, "Open Accessibility Settings…", #selector(openAXSettings))
            add(menu, "Reset Accessibility Entry (switch on but not working)…", #selector(resetPermissionEntry))
        }
        let login = NSMenuItem(title: "Launch at Login", action: #selector(toggleLogin), keyEquivalent: "")
        login.state = SMAppService.mainApp.status == .enabled ? .on : .off
        login.target = self
        menu.addItem(login)
        menu.addItem(.separator())
        add(menu, "Quit FZ Window Manager", #selector(quit))
    }

    private func add(_ menu: NSMenu, _ title: String, _ action: Selector) {
        let item = NSMenuItem(title: title, action: action, keyEquivalent: "")
        item.target = self
        menu.addItem(item)
    }

    @objc private func togglePause() {
        paused.toggle()
        if paused { drag.cancel(.snappingDisabled) }
    }

    @objc private func reloadAction() {
        reloadConfig(showErrors: true)
        lastResult = configErrors.isEmpty ? "Configuration reloaded" : "Reload failed"
    }

    @objc private func openEditor() {
        if let url = NSWorkspace.shared.urlForApplication(withBundleIdentifier: "local.fzmac.zoneeditor") {
            NSWorkspace.shared.openApplication(at: url, configuration: NSWorkspace.OpenConfiguration())
        } else {
            lastResult = "Zone Editor not found (install it to ~/Applications)"
        }
    }

    @objc private func openAXSettings() {
        _ = Accessibility.isTrusted(prompt: true)
        Accessibility.openAccessibilitySettings()
    }

    @objc private func toggleLogin() {
        do {
            if SMAppService.mainApp.status == .enabled {
                try SMAppService.mainApp.unregister()
            } else {
                try SMAppService.mainApp.register()
            }
        } catch {
            let alert = NSAlert()
            alert.messageText = "Could not change “Launch at Login”"
            alert.informativeText = "\(error.localizedDescription)\n\nYou can add the app manually in System Settings → General → Login Items."
            NSApp.activate()
            alert.runModalWithoutAnimation()
        }
    }

    @objc private func quit() { NSApp.terminate(nil) }
}
