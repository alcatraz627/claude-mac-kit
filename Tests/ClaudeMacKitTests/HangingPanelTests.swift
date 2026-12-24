import AppKit
import SwiftUI
import Testing
@testable import ClaudeMacKit

@MainActor
struct HangingPanelTests {
    let screen = NSRect(x: 0, y: 0, width: 1000, height: 770)

    @Test func itHangsUnderTheIconAndStaysOnTheScreen() {
        let middle = HangingPanel.place(NSSize(width: 300, height: 200), under: NSRect(x: 500, y: 776, width: 20, height: 24), in: screen)
        #expect(middle.midX == 510 && middle.maxY == 771)
        let corner = HangingPanel.place(NSSize(width: 300, height: 200), under: NSRect(x: 980, y: 776, width: 20, height: 24), in: screen)
        #expect(corner.maxX == 994)
    }

    @Test func itsTopStaysWhenTheContentGrows() {
        let icon = NSWindow(contentRect: NSRect(x: 200, y: 600, width: 20, height: 24), styleMask: .borderless, backing: .buffered, defer: true)
        let p = HangingPanel()
        p.contentView = NSHostingView(rootView: Color.clear.frame(width: 200, height: 100))
        p.hang(below: icon.contentView!)
        let top = p.frame.maxY
        p.setFrame(NSRect(x: p.frame.minX, y: p.frame.minY, width: 200, height: 260), display: false)
        #expect(p.frame.maxY == top && p.frame.height == 260)
    }

    @Test func anArrowReachesThePanelBeforeItsControls() {
        final class Control: NSView {
            var heard: [UInt16] = []
            override var acceptsFirstResponder: Bool { true }
            override func keyDown(with e: NSEvent) { heard.append(e.keyCode) }
        }
        let p = HangingPanel(), control = Control()
        p.contentView = control
        p.makeFirstResponder(control)
        var heard: [UInt16] = []
        p.onKey = { heard.append($0.keyCode); return true }
        func key(_ code: UInt16, _ flags: NSEvent.ModifierFlags) -> NSEvent {
            NSEvent.keyEvent(with: .keyDown, location: .zero, modifierFlags: flags, timestamp: 0, windowNumber: 0, context: nil,
                             characters: "x", charactersIgnoringModifiers: "x", isARepeat: false, keyCode: code)!
        }
        p.sendEvent(key(125, []))
        p.sendEvent(key(8, .command))
        #expect(heard == [125])
        #expect(!control.heard.contains(125), "a key the panel used goes no further")
        p.onKey = { _ in false }
        p.sendEvent(key(126, []))
        #expect(control.heard.contains(126), "one it did not use reaches the control")
        p.onCommandKey = { $0 == "x" }
        #expect(p.performKeyEquivalent(with: key(7, .command)))
    }

    /// The press on the icon is the hard one: wherever macOS reports it, one click must not close and open again.
    @Test func onePressOnTheIconNeverClosesAndOpensAgain() {
        let item = NSStatusBar.system.statusItem(withLength: 0)
        defer { NSStatusBar.system.removeStatusItem(item) }
        var closed = 0
        let outside = OutsideClick(icon: item) { closed += 1 }
        outside.pressed(left: true, onIcon: true)
        #expect(closed == 0 && !outside.justClosed)
        // The icon drawn on a second display is not where the app thinks its icon is.
        outside.pressed(left: true, onIcon: false)
        #expect(closed == 1 && outside.justClosed)
        // A right click is for the menu, which opens whatever was closed.
        outside.pressed(left: false, onIcon: false)
        #expect(closed == 2 && !outside.justClosed)
    }

    @Test func aNewPressOnTheIconOpensAtOnce() {
        let item = NSStatusBar.system.statusItem(withLength: 0)
        defer { NSStatusBar.system.removeStatusItem(item) }
        let outside = OutsideClick(icon: item) {}
        var presses: UInt32 = 7
        outside.presses = { presses }
        outside.pressed(left: true, onIcon: false)
        #expect(outside.justClosed)
        presses += 1
        #expect(!outside.justClosed, "a second press is not the one that closed the panel")
    }

    @Test func aQuestionAskedFromThePanelKeepsItOpen() {
        let item = NSStatusBar.system.statusItem(withLength: 0)
        defer { NSStatusBar.system.removeStatusItem(item) }
        var closed = 0
        let outside = OutsideClick(icon: item) { closed += 1 }
        let far = NSRect(x: -4000, y: -4000, width: 200, height: 100)
        func window(_ style: NSWindow.StyleMask) -> NSWindow {
            let w = NSWindow(contentRect: far, styleMask: style, backing: .buffered, defer: false)
            w.isReleasedWhenClosed = false
            return w
        }
        /// Asks on a window, presses elsewhere, answers, and says how many times the panel closed.
        func pressWhileAsking(on parent: NSWindow) -> Int {
            let before = closed, sheet = window(.titled)
            parent.orderFront(nil)
            parent.beginSheet(sheet)
            #expect(parent.attachedSheet === sheet)
            outside.pressed(left: true, onIcon: false)
            parent.endSheet(sheet)
            parent.orderOut(nil)
            return closed - before
        }
        #expect(pressWhileAsking(on: window(.borderless)) == 0)
        #expect(pressWhileAsking(on: window(.titled)) == 1, "a sheet on the app's own window does not hold the panel")
        outside.pressed(left: true, onIcon: false)
        #expect(closed == 2, "once it is answered, a press elsewhere closes the panel again")
    }

    @Test func onePanelTallerThanTheScreenScrolls() async throws {
        final class Model: ObservableObject { @Published var height: CGFloat = 3000 }
        struct Tall: View { @ObservedObject var m: Model; var body: some View { Color.red.frame(width: 200, height: m.height) } }
        let icon = NSWindow(contentRect: NSRect(x: 200, y: 700, width: 20, height: 24), styleMask: .borderless, backing: .buffered, defer: true)
        let area = try #require((icon.screen ?? NSScreen.main)?.visibleFrame), m = Model()
        func open() -> HangingPanel {
            let p = HangingPanel(), host = NSHostingController(rootView: Tall(m: m))
            host.sizingOptions = [.preferredContentSize]
            p.contentViewController = host
            p.hang(below: icon.contentView!)
            return p
        }
        func scroll(_ p: HangingPanel) -> NSScrollView? { p.contentView as? NSScrollView }
        func soon(_ done: () -> Bool) async -> Bool {
            for _ in 0..<60 where !done() { try? await Task.sleep(nanoseconds: 50_000_000) }
            return done()
        }
        let p = open()
        #expect(p.frame.minY >= area.minY && p.frame.width == 200)
        #expect(scroll(p)?.documentView?.frame.height == 3000 && scroll(p)?.documentVisibleRect.minY == 0)
        m.height = 150
        #expect(await soon { p.frame.height == 150 }, "it follows its content back down")
        // One that fits is left as it is, until it grows past the foot of the screen.
        let q = open()
        #expect(scroll(q) == nil && q.frame.height == 150)
        let top = q.frame.maxY
        m.height = 3000
        #expect(await soon { scroll(q) != nil && q.frame.minY >= area.minY })
        #expect(q.frame.maxY == top && scroll(q)?.documentView?.frame.height == 3000)
    }

    @Test func aRehearsalTakesAnyDistance() {
        let w = NSWindow(contentRect: NSRect(x: -5000, y: -5000, width: 300, height: 300), styleMask: .borderless, backing: .buffered, defer: true)
        #expect(KitRehearsal(into: NSTemporaryDirectory()) { w }.run("scroll -2147483648") == 0)
    }

    @Test func theFirstPressOnAPanelThatLostTheKeyboardTakesItBack() {
        let p = HangingPanel(), card = HangingPanel(interactive: false)
        #expect(p.canBecomeKey && !card.canBecomeKey && !p.canBecomeMain && card.ignoresMouseEvents)
        #expect(!p.canHide && !p.hidesOnDeactivate, "the icon still answers after the app was hidden")
    }
}
