import AppKit
import FZPlatform

if CommandLine.arguments.contains("--diagnose") {
    Diagnose.run()
    exit(0)
}

let app = NSApplication.shared
let delegate = AppDelegate()
app.delegate = delegate
app.setActivationPolicy(.accessory) // menu bar only, no Dock icon (D15)
app.run()
