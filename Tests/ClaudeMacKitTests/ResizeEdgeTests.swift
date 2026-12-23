import AppKit
import Testing
@testable import ClaudeMacKit

/// The edge is caught where a hand would reach for it, and a drag moves only that edge.
@Suite @MainActor struct ResizeEdgeTests {
    private let size = NSSize(width: 420, height: 320)

    @Test func sidesAndCornersAreWideEnoughToCatch() {
        func at(_ x: CGFloat, _ y: CGFloat) -> ResizeEdge.Part { ResizeEdge.part(at: NSPoint(x: x, y: y), in: size) }
        #expect(at(1, 160) == .left && at(13, 160) == .left && at(419, 160) == .right)
        #expect(at(210, 319) == .top && at(210, 1) == .bottom)
        // a corner is caught along both of its sides, not only at its point
        #expect(at(2, 30) == [.left, .bottom] && at(30, 2) == [.left, .bottom] && at(418, 318) == [.right, .top])
        #expect(at(20, 160).isEmpty && at(210, 160).isEmpty)
    }

    @Test func aFoldedWindowGivesOnlyItsWidth() {
        let row = NSSize(width: 420, height: 50)
        #expect(ResizeEdge.part(at: NSPoint(x: 2, y: 2), in: row, widthOnly: true) == .left)
        #expect(ResizeEdge.part(at: NSPoint(x: 200, y: 2), in: row, widthOnly: true).isEmpty)
    }

    @Test func theFarSidesStayPutEvenAtTheSmallestSize() {
        let f = NSRect(x: 100, y: 100, width: 400, height: 300), least = NSSize(width: 200, height: 150)
        let r = ResizeEdge.resized(f, [.left, .bottom], by: NSPoint(x: 900, y: 900), minimum: least)
        #expect(r == NSRect(x: 300, y: 250, width: 200, height: 150))
        #expect(ResizeEdge.resized(f, .right, by: NSPoint(x: 50, y: 70), minimum: least) == NSRect(x: 100, y: 100, width: 450, height: 300))
    }

    @Test func theGlowTakesThePlaceOfTheWindowsShadow() {
        let edge = ResizeEdge(NSView())
        let w = NSWindow(contentRect: NSRect(x: -5000, y: -5000, width: 420, height: 320), styleMask: [.borderless], backing: .buffered, defer: false)
        w.contentView = edge
        w.hasShadow = true
        edge.light(.right, over: true)
        #expect(!w.hasShadow)
        edge.light([], over: false)
        #expect(w.hasShadow)
        // a window that never had one is not given one
        w.hasShadow = false
        edge.light(.right, over: true); edge.light([], over: false)
        #expect(!w.hasShadow)
    }

    @Test func contentThatWillNotShrinkDoesNotPushTheWindowAway() {
        let inner = NSView()
        inner.widthAnchor.constraint(greaterThanOrEqualToConstant: 300).isActive = true
        let edge = ResizeEdge(inner)
        let w = NSWindow(contentRect: NSRect(x: -5000, y: -5000, width: 420, height: 320), styleMask: [.borderless], backing: .buffered, defer: false)
        w.contentView = edge
        let start = w.frame
        edge.drag(.left, from: start, by: NSPoint(x: 250, y: 0))
        #expect(w.frame.width >= 320 && w.frame.maxX == start.maxX)
        #expect(ResizeEdge.contentFrame(for: ResizeEdge.windowFrame(for: start)) == start)
    }
}

/// A panel under the menu bar is caught by its foot alone.
@Suite @MainActor struct HangingEdgeTests {
    @Test func onlyTheSidesNamedAreCaughtAndGetAMargin() {
        let size = NSSize(width: 360, height: 610)
        func at(_ x: CGFloat, _ y: CGFloat) -> ResizeEdge.Part { ResizeEdge.part(at: NSPoint(x: x, y: y), in: size, parts: .bottom, reach: 20) }
        #expect(at(180, 1) == .bottom && at(180, 29) == .bottom && at(2, 2) == .bottom)
        #expect(at(180, 31).isEmpty && at(1, 300).isEmpty && at(180, 609).isEmpty)
        let card = NSRect(x: 50, y: 100, width: 360, height: 600)
        #expect(ResizeEdge.windowFrame(for: card, .bottom) == NSRect(x: 50, y: 90, width: 360, height: 610))
        #expect(ResizeEdge.contentFrame(for: ResizeEdge.windowFrame(for: card, .bottom), .bottom) == card)
    }

    @Test func itsTopStaysAndItStopsAtBothEnds() {
        let edge = ResizeEdge(NSView(), parts: .bottom)
        let w = NSWindow(contentRect: NSRect(x: -5000, y: -5000, width: 360, height: 610), styleMask: [.borderless], backing: .buffered, defer: false)
        w.contentView = edge
        edge.minimum = NSSize(width: 360, height: 400); edge.maximum = NSSize(width: 360, height: 800)
        let start = w.frame
        for (by, height) in [(CGFloat(-900), CGFloat(810)), (900, 410)] {
            edge.drag(.bottom, from: start, by: NSPoint(x: 40, y: by))
            #expect(w.frame.height == height && w.frame.maxY == start.maxY && w.frame.width == 360)
        }
    }

    @Test func theSoftGlowLeavesTheShadowAlone() {
        let edge = ResizeEdge(NSView(), parts: .bottom)
        let w = NSWindow(contentRect: NSRect(x: -5000, y: -5000, width: 360, height: 610), styleMask: [.borderless], backing: .buffered, defer: false)
        w.contentView = edge
        w.hasShadow = true
        edge.light([], over: true)
        #expect(w.hasShadow)
        edge.light(.bottom)
        #expect(!w.hasShadow)
    }
}
