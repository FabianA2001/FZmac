import AppKit
import FZPlatform
import SwiftUI

final class EditorAppDelegate: NSObject, NSApplicationDelegate, NSWindowDelegate {
    private var window: NSWindow!
    private var model: EditorModel!

    func applicationDidFinishLaunching(_ notification: Notification) {
        buildMainMenu()
        let args = CommandLine.arguments
        if args.contains("--snapshot") { NSApp.appearance = NSAppearance(named: .aqua) } // readable PNGs
        model = EditorModel()
        if let i = args.firstIndex(of: "--select"), i + 1 < args.count { model.selectZone(args[i + 1]) }
        window = NSWindow(contentRect: NSRect(x: 0, y: 0, width: 1180, height: 720),
                          styleMask: [.titled, .closable, .miniaturizable, .resizable],
                          backing: .buffered, defer: false)
        window.title = "FZ Zone Editor"
        window.disableAnimations()
        window.isReleasedWhenClosed = false
        window.contentMinSize = NSSize(width: 980, height: 520)
        window.contentView = NSHostingView(rootView: ContentView(model: model))
        window.delegate = self
        window.center()
        window.setFrameAutosaveName("FZZoneEditorMain")
        window.makeKeyAndOrderFront(nil)
        NSApp.activate()
        NotificationCenter.default.addObserver(forName: NSApplication.didChangeScreenParametersNotification,
                                               object: nil, queue: .main) { [weak self] _ in self?.model.refreshDisplays() }
        // Developer aid: `--snapshot <png>` renders the window into a PNG and quits (no screen recording needed).
        if let i = CommandLine.arguments.firstIndex(of: "--snapshot"), i + 1 < CommandLine.arguments.count {
            let path = CommandLine.arguments[i + 1]
            DispatchQueue.main.asyncAfter(deadline: .now() + 1.5) { [weak self] in
                guard let view = self?.window.contentView,
                      let rep = view.bitmapImageRepForCachingDisplay(in: view.bounds) else { exit(1) }
                view.cacheDisplay(in: view.bounds, to: rep)
                try? rep.representation(using: .png, properties: [:])?.write(to: URL(fileURLWithPath: path))
                exit(0)
            }
        }
    }

    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool { true }

    func applicationShouldTerminate(_ sender: NSApplication) -> NSApplication.TerminateReply {
        confirmDiscard() ? .terminateNow : .terminateCancel
    }

    func windowShouldClose(_ sender: NSWindow) -> Bool { confirmDiscard() }

    /// Returns true if it is OK to close (saved, discarded or nothing to save).
    private func confirmDiscard() -> Bool {
        guard let model, model.isDirty else { return true }
        let alert = NSAlert()
        alert.messageText = "Save changes to the configuration?"
        alert.addButton(withTitle: "Save")
        alert.addButton(withTitle: "Cancel")
        alert.addButton(withTitle: "Don’t Save")
        switch alert.runModalWithoutAnimation() {
        case .alertFirstButtonReturn:
            if model.save() {
                model.markCleanForQuit()
                return true
            }
            return false
        case .alertThirdButtonReturn:
            model.markCleanForQuit()
            return true
        default: return false
        }
    }

    private func buildMainMenu() {
        let main = NSMenu()
        let appItem = NSMenuItem()
        let appMenu = NSMenu()
        appMenu.addItem(withTitle: "Quit FZ Zone Editor", action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q")
        appItem.submenu = appMenu
        main.addItem(appItem)

        let fileItem = NSMenuItem()
        let file = NSMenu(title: "File")
        file.addItem(item("Save", #selector(save), "s"))
        file.addItem(item("Revert to Saved", #selector(revert), ""))
        file.addItem(.separator())
        file.addItem(item("Import…", #selector(importConfig), "o"))
        file.addItem(item("Export…", #selector(exportConfig), "e"))
        file.addItem(.separator())
        file.addItem(withTitle: "Close Window", action: #selector(NSWindow.performClose(_:)), keyEquivalent: "w")
        fileItem.submenu = file
        main.addItem(fileItem)

        // Standard edit menu so text fields support copy/paste.
        let editItem = NSMenuItem()
        let edit = NSMenu(title: "Edit")
        edit.addItem(withTitle: "Cut", action: #selector(NSText.cut(_:)), keyEquivalent: "x")
        edit.addItem(withTitle: "Copy", action: #selector(NSText.copy(_:)), keyEquivalent: "c")
        edit.addItem(withTitle: "Paste", action: #selector(NSText.paste(_:)), keyEquivalent: "v")
        edit.addItem(withTitle: "Select All", action: #selector(NSText.selectAll(_:)), keyEquivalent: "a")
        editItem.submenu = edit
        main.addItem(editItem)
        NSApp.mainMenu = main
    }

    private func item(_ title: String, _ action: Selector, _ key: String) -> NSMenuItem {
        let i = NSMenuItem(title: title, action: action, keyEquivalent: key)
        i.target = self
        return i
    }

    @objc private func save() { model.save() }
    @objc private func revert() { model.revert() }
    @objc private func importConfig() { model.importConfig() }
    @objc private func exportConfig() { model.exportConfig() }
}
