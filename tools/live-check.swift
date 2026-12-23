// Uses a menu bar app the way a person does, with the real pointer, on the real
// screen: the round no picture made out of sight can stand in for.
//
//     swift tools/live-check.swift "Audio Doctor" <folder for the pictures>
//
// It moves the pointer and clicks, so it asks s4s before every press and stops
// when there is no turn, or none on the screen. It types nothing, changes no
// setting, clicks only the app's own icon and an empty stretch of the menu bar,
// and puts the pointer back. Exit 0 when every check passed.
import AppKit
import ApplicationServices

let args = CommandLine.arguments.dropFirst()
guard let name = args.first else { print("usage: swift live-check.swift \"App Name\" [folder]"); exit(2) }
let folder = args.dropFirst().first ?? NSTemporaryDirectory()
try? FileManager.default.createDirectory(atPath: folder, withIntermediateDirectories: true)

func stop(_ why: String) -> Never { print("STOPPED  \(why)"); exit(2) }
func sleep(_ s: Double) { RunLoop.main.run(until: Date().addingTimeInterval(s)) }
@discardableResult func command(_ path: String, _ args: [String]) -> (Int32, String) {
    let p = Process(), out = Pipe()
    p.executableURL = URL(fileURLWithPath: path)
    p.arguments = args
    (p.standardOutput, p.standardError) = (out, Pipe())
    guard (try? p.run()) != nil else { return (-1, "") }
    let said = String(data: out.fileHandleForReading.readDataToEndOfFile(), encoding: .utf8) ?? ""
    p.waitUntilExit()
    return (p.terminationStatus, said)
}

let s4s = NSHomeDirectory() + "/.claude/scripts/s4s/s4s"
/// A turn can be for the processor or the microphone alone, and `holds` says yes to those too.
func hasTheScreen() -> Bool {
    guard command(s4s, ["holds"]).0 == 0, let me = ["CLAUDE_CODE_SESSION_ID", "CODEX_THREAD_ID"].lazy.compactMap({ ProcessInfo.processInfo.environment[$0] }).first(where: { !$0.isEmpty }),
          let all = try? JSONSerialization.jsonObject(with: Data(command(s4s, ["status", "--json"]).1.utf8)) as? [String: Any] else { return false }
    return (all["slots"] as? [[String: Any]] ?? []).contains { $0["sid"] as? String == me && ($0["needs"] as? [String] ?? []).contains("screen") }
}
let was = CGEvent(source: nil)?.location ?? .zero
var moved = false
func putBack() { if moved { CGWarpMouseCursorPosition(was) } }
func mine() { if FileManager.default.fileExists(atPath: s4s), !hasTheScreen() { putBack(); stop("no turn on the screen: s4s ask --needs screen") } }
mine()

guard let app = NSWorkspace.shared.runningApplications.first(where: { $0.localizedName == name || $0.bundleURL?.deletingPathExtension().lastPathComponent == name }) else {
    stop("\(name) is not running")
}
let pid = app.processIdentifier
print("app      \(app.bundleURL?.path ?? "no bundle"), pid \(pid), in the Dock: \(app.activationPolicy == .regular ? "yes" : "no")")

/// The icon's place, asked of the app itself.
func icon() -> CGRect? {
    var bar: CFTypeRef?, kids: CFTypeRef?
    guard AXUIElementCopyAttributeValue(AXUIElementCreateApplication(pid), "AXExtrasMenuBar" as CFString, &bar) == .success, let bar,
          AXUIElementCopyAttributeValue(bar as! AXUIElement, kAXChildrenAttribute as CFString, &kids) == .success,
          let first = (kids as? [AXUIElement])?.first else { return nil }
    var at: CFTypeRef?, size: CFTypeRef?, p = CGPoint.zero, s = CGSize.zero
    guard AXUIElementCopyAttributeValue(first, kAXPositionAttribute as CFString, &at) == .success, let at, AXValueGetValue(at as! AXValue, .cgPoint, &p),
          AXUIElementCopyAttributeValue(first, kAXSizeAttribute as CFString, &size) == .success, let size, AXValueGetValue(size as! AXValue, .cgSize, &s) else { return nil }
    return CGRect(origin: p, size: s)
}
/// The app's windows on the screen above ordinary ones: its panel or its hover card.
func floating() -> [(id: Int, box: CGRect)] {
    let all = CGWindowListCopyWindowInfo([.optionOnScreenOnly, .excludeDesktopElements], kCGNullWindowID) as? [[String: Any]] ?? []
    return all.compactMap { w in
        guard w[kCGWindowOwnerPID as String] as? Int32 == pid, (w[kCGWindowLayer as String] as? Int ?? 0) > 0,
              let b = w[kCGWindowBounds as String] as? NSDictionary, let box = CGRect(dictionaryRepresentation: b), box.height > 60,
              (w[kCGWindowAlpha as String] as? Double ?? 1) > 0.05 else { return nil }
        return (w[kCGWindowNumber as String] as? Int ?? 0, box)
    }
}
func wait(_ limit: Double = 2, _ done: () -> Bool) -> Bool {
    let end = Date().addingTimeInterval(limit)
    while Date() < end { if done() { return true }; sleep(0.05) }
    return done()
}

/// The middle of the widest empty stretch of the main screen's menu bar, between the menus
/// and the icons. Nil when it is hidden or full.
func emptyPlace() -> CGPoint? {
    let bar = CGDisplayBounds(CGMainDisplayID()), y = bar.minY + 12, step: CGFloat = 10, all = AXUIElementCreateSystemWide()
    func isEmpty(_ x: CGFloat) -> Bool {
        var there: AXUIElement?, role: CFTypeRef?
        guard AXUIElementCopyElementAtPosition(all, Float(x), Float(y), &there) == .success, let there,
              AXUIElementCopyAttributeValue(there, kAXRoleAttribute as CFString, &role) == .success else { return false }
        return role as? String == kAXMenuBarRole
    }
    var widest: ClosedRange<CGFloat>?, from: CGFloat?
    for x in stride(from: bar.minX, to: bar.maxX, by: step) {
        guard isEmpty(x) else { from = nil; continue }
        from = from ?? x
        if let from, x - from > widest.map({ $0.upperBound - $0.lowerBound }) ?? 60 { widest = from...x }
    }
    return widest.map { CGPoint(x: ($0.lowerBound + $0.upperBound) / 2, y: y) }
}
func move(_ p: CGPoint) { mine(); moved = true; CGEvent(mouseEventSource: nil, mouseType: .mouseMoved, mouseCursorPosition: p, mouseButton: .left)?.post(tap: .cghidEventTap) }
func click(_ p: CGPoint) {
    move(p); sleep(0.15)
    for t in [CGEventType.leftMouseDown, .leftMouseUp] { CGEvent(mouseEventSource: nil, mouseType: t, mouseCursorPosition: p, mouseButton: .left)?.post(tap: .cghidEventTap); sleep(0.06) }
}

var failed = 0
func check(_ what: String, _ ok: Bool, _ more: String = "") { print("\(ok ? "ok  " : "FAIL")     \(what)\(more.isEmpty ? "" : ": \(more)")"); if !ok { failed += 1 } }
func shot(_ id: Int, _ file: String) { command("/usr/sbin/screencapture", ["-x", "-o", "-l", "\(id)", "\(folder)/\(file).png"]); print("picture  \(folder)/\(file).png") }

guard AXIsProcessTrusted() else { stop("this terminal may not use Accessibility") }
guard let at = icon() else { stop("no icon in the menu bar") }
let spot = CGPoint(x: at.midX, y: at.midY)
mine()
if !floating().isEmpty { click(spot); _ = wait { floating().isEmpty } }
guard floating().isEmpty else { stop("its panel is open and does not close; is it pinned?") }

// The hover card, for the apps that have one.
move(spot)
if wait(2, { !floating().isEmpty }), let card = floating().first { check("resting on the icon shows a card", true); shot(card.id, "hover") } else { print("none     no hover card") }

click(spot)
let open = wait { floating().contains { $0.box.height > 120 } }
sleep(0.6)
let panel = floating().max { $0.box.height < $1.box.height }
check("one press on the icon opens the panel", open)
if let panel {
    check("it hangs under the icon", panel.box.minY >= at.maxY - 2 && panel.box.minY - at.maxY < 16 && panel.box.minX <= at.midX && panel.box.maxX >= at.midX,
          "\(Int(panel.box.minY - at.maxY)) points below")
    shot(panel.id, "panel")
}
click(spot)
check("a second press closes it", wait { floating().allSatisfy { $0.id != panel?.id } })
sleep(0.8)
check("and it stays closed", floating().allSatisfy { $0.id != panel?.id })

click(spot)
_ = wait { !floating().isEmpty }
sleep(0.4)
if let place = emptyPlace() {
    click(place)
    check("a press elsewhere closes it", wait { floating().isEmpty })
} else {
    print("none     no empty place in the menu bar to press")
    click(spot)
    _ = wait { floating().isEmpty }
}

app.hide()
sleep(0.6)
click(spot)
check("it still opens after the app was hidden", wait { !floating().isEmpty })
sleep(0.4)
click(spot)
_ = wait { floating().isEmpty }
putBack()
print(failed == 0 ? "PASS" : "\(failed) FAILED")
exit(failed == 0 ? 0 : 1)
