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

    @Test func theFirstPressOnAPanelThatLostTheKeyboardTakesItBack() {
        let p = HangingPanel(), card = HangingPanel(interactive: false)
        #expect(p.canBecomeKey && !card.canBecomeKey && !p.canBecomeMain && card.ignoresMouseEvents)
        #expect(!p.canHide && !p.hidesOnDeactivate, "the icon still answers after the app was hidden")
    }
}
