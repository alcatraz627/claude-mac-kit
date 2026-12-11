// Proves a plain swiftc build can import and link ClaudeMacKit.
//
//   swiftc $(scripts/build-static.sh --flags) scripts/swiftc-probe.swift -o .build/swiftc-probe
//   .build/swiftc-probe     prints "probe ok" and exits 0
import AppKit
import ClaudeMacKit

let effect = VisualEffect(material: .sidebar, cornerRadius: 4)
precondition(DockPresence.switcherKey == "appSwitcher")
precondition(DockPresence.switcherDefault == false)
precondition(effect.cornerRadius == 4)
MainActor.assumeIsolated {
    _ = NSApplication.shared
    AppMenu.install(appName: "Probe")
    precondition(NSApp.mainMenu?.items.count == 3)
}
print("probe ok")
