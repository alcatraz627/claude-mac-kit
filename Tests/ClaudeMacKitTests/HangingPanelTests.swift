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
        let p = HangingPanel()
        var heard: [UInt16] = []
        p.onKey = { heard.append($0.keyCode); return true }
        func key(_ code: UInt16, _ flags: NSEvent.ModifierFlags) -> NSEvent {
            NSEvent.keyEvent(with: .keyDown, location: .zero, modifierFlags: flags, timestamp: 0, windowNumber: 0, context: nil,
                             characters: "x", charactersIgnoringModifiers: "x", isARepeat: false, keyCode: code)!
        }
        p.sendEvent(key(125, []))
        p.sendEvent(key(8, .command))
        #expect(heard == [125])
        p.onCommandKey = { $0 == "x" }
        #expect(p.performKeyEquivalent(with: key(7, .command)))
    }
}
