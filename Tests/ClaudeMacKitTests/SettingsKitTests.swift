import AppKit
import SwiftUI
import Testing
@testable import ClaudeMacKit

/// The apps head their changelogs in different ways; all must read.
@Test func notesReadEveryHeadingTheAppsUse() {
    let n = SettingsKit.Notes.parse("""
    # Changelog
    ## Unreleased
    - not out yet
    ## 1.2.0 (2026-12-22)
    ### Added
    - one line
      that runs on
    ## [1.1.0] - 2026-12-01
    - no group
    ## v1.0.0
    ### Fixed
    - first
    """)
    #expect(n.map(\.version) == ["1.2.0", "1.1.0", "1.0.0"])
    #expect(n.map(\.date) == ["2026-12-22", "2026-12-01", ""])
    #expect(n.first?.groups == [.init(title: "Added", items: ["one line that runs on"])])
    #expect(n[1].groups.first?.items == ["no group"])
}

@Test func versionsCompareByNumber() {
    #expect(SettingsKit.isNewer("v1.10.0", than: "1.9.2"))
    #expect(SettingsKit.isNewer("0.2", than: "0.1.9"))
    #expect(!SettingsKit.isNewer("1.0", than: "1.0.0"))
}

private let pages: [SettingsKit.Page] = [.init("look", "Look", "paintbrush", .blue), .init("alerts", "Alerts", "bell", .red)]
private let settings: [SettingsKit.Setting] = [
    .init("theme", "Theme", page: "look", words: "dark light"),
    .init("sound", "Alert sound", page: "alerts"),
    .init("when", "CPU above", page: "alerts", words: "sound threshold"),
    .init("gone", "Sound of a page that is hidden", page: "hidden"),
]

@Test func searchPutsPagesThenNamesThenOtherWords() {
    func ids(_ q: String) -> [String] { SettingsKit.find(q, in: settings, pages: pages).map(\.id) }
    #expect(ids("alert") == ["page-alerts", "sound", "when"])
    #expect(ids("sound") == ["sound", "when"])          // never one on a page that is not there
    #expect(ids("THEME dark") == ["theme"])             // every word, in any order and case
    #expect(ids("dark sound") == [] && ids("  ") == [])
}

@Test @MainActor func searchWalksItsMatchesAndStartsAgain() {
    let s = SettingsKit.Search(settings, pages: pages)
    s.query = "alert"
    #expect(s.current?.page == "alerts" && s.lit == nil)   // a page has no row to light
    s.step(1)
    #expect(s.lit == "sound")
    s.step(-2)
    #expect(s.lit == "when")                               // round the end
    s.query = "theme"
    #expect(s.at == 0 && s.lit == "theme")
    s.clear()
    #expect(!s.isOn && s.current == nil)
}

@Test func sizesKeepTheirOldNamesAndStopAtTheEnds() {
    #expect(["small", "medium", "large"].allSatisfy { SettingsKit.Size(rawValue: $0) != nil })
    #expect(SettingsKit.Size.largest.moved(1) == .largest && SettingsKit.Size.small.moved(-1) == .smallest)
    #expect(SettingsKit.Size.medium.text() == 1 && SettingsKit.Size.small.text(drawnAt: .small) == 1)
    #expect(SettingsKit.Size.allCases.allSatisfy { ($0.text() - 1).magnitude >= ($0.space() - 1).magnitude })
}

@Test @MainActor func aBannerThatHoldsStillStopsWhatMovesInAMaskToo() {
    let v = SettingsKit.BannerView(), row = CALayer(), light = CALayer()
    v.stage.addSublayer(row)
    row.mask = light
    v.frame = NSRect(x: 0, y: 0, width: 200, height: 60)
    let a = CABasicAnimation(keyPath: "position.x")
    a.repeatCount = .infinity
    for l in [row, light] { l.add(a, forKey: "pass") }
    v.refresh(restart: true)                               // in no window, so nothing may move
    #expect(row.animationKeys() == nil && light.animationKeys() == nil)
}

/// The box as a person uses it, in a window nobody sees.
@Suite(.serialized) @MainActor struct SearchBoxTests {
    final class Place { var id = "look" }

    private func window(_ view: some View) -> NSWindow {
        let w = NSWindow(contentRect: NSRect(x: -5000, y: -5000, width: 700, height: 400), styleMask: [.borderless], backing: .buffered, defer: false)
        w.isReleasedWhenClosed = false
        w.contentView = NSHostingView(rootView: view)
        w.orderFrontRegardless()
        return w
    }
    private func box(in v: NSView?) -> SettingsKit.SearchBox.Field? {
        guard let v else { return nil }
        return v as? SettingsKit.SearchBox.Field ?? v.subviews.lazy.compactMap { box(in: $0) }.first
    }
    private func soon(_ done: () -> Bool) async -> Bool {
        for _ in 0..<60 where !done() { try? await Task.sleep(nanoseconds: 50_000_000) }
        return done()
    }

    @Test(arguments: [true, false]) func typingGoesToThePageAndTheKeysWalkTheMatches(along top: Bool) async throws {
        let s = SettingsKit.Search(settings, pages: pages), place = Place()
        let at = Binding(get: { place.id }, set: { place.id = $0 })
        let facts = SettingsKit.Facts(name: "Test", line: "", version: "1", repo: URL(string: "https://example.com")!, places: [])
        let w = top
            ? window(SettingsKit.TopBar(facts, state: "", tabs: [], settings: pages, place: at, look: .constant(.system), size: .constant(.medium), search: s,
                                        icon: { Color.clear }, back: { Color.clear }))
            : window(SettingsKit.Shell(facts, pages: pages, chosen: at, look: .constant(.system), size: .constant(.medium), search: s,
                                       icon: { Color.clear }, back: { Color.clear }, content: { _ in Color.clear }))
        defer { w.close() }
        #expect(await soon { box(in: w.contentView) != nil })
        let field = try #require(box(in: w.contentView)), keys = try #require(field.delegate as? SettingsKit.SearchBox.Keys)
        func press(_ key: Selector) { _ = keys.control(field, textView: NSTextView(), doCommandBy: key) }

        field.stringValue = "sound"
        keys.controlTextDidChange(Notification(name: NSControl.textDidChangeNotification, object: field))
        #expect(await soon { place.id == "alerts" })
        #expect(s.lit == "sound")
        press(#selector(NSResponder.moveDown(_:)))
        #expect(s.lit == "when")
        press(#selector(NSResponder.moveUp(_:)))
        #expect(s.lit == "sound")
        press(#selector(NSResponder.cancelOperation(_:)))
        #expect(!s.isOn)
        #expect(await soon { field.stringValue.isEmpty })
        #expect(place.id == "alerts")                      // the page found stays when the search ends
    }

    /// The disk can be slow, and a window waiting for it does not answer.
    @Test func theCostIsNeverReadWhereTheWindowWaitsForIt() async {
        final class Reads: @unchecked Sendable {
            private let lock = NSLock()
            private var all: [Bool] = []
            func add(_ main: Bool) { lock.withLock { all.append(main) } }
            var onMain: [Bool] { lock.withLock { all } }
        }
        let reads = Reads(), usual = SettingsKit.CostChip.source
        defer { SettingsKit.CostChip.source = usual }
        SettingsKit.CostChip.source = {
            reads.add(pthread_main_np() != 0)
            return AppCost(id: "a", name: "A", cpu: 0, mem: 7, hours: [])
        }
        let facts = SettingsKit.Facts(name: "Test", line: "", version: "1", repo: URL(string: "https://example.com")!, places: [])
        let about = SettingsKit.About(facts, notes: [], icon: { Color.clear }, back: { Color.clear }, checker: { Color.clear })
        let w = window(VStack { SettingsKit.CostChip {}; about })
        defer { w.close() }
        #expect(await soon { reads.onMain.count >= 2 })
        #expect(!reads.onMain.contains(true))
        for _ in 0..<10 { _ = SettingsKit.CostChip {} }
        #expect(reads.onMain.count == 2, "drawing the bar again reads nothing")
    }
}
