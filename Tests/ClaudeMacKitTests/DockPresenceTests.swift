import Foundation
import Testing
@testable import ClaudeMacKit

/// The Dock setting reads off when nothing is stored, and a stored value wins.
@Suite struct DockPresenceTests {
    private func freshDefaults() -> UserDefaults {
        let name = "ClaudeMacKitTests.\(UUID().uuidString)"
        let d = UserDefaults(suiteName: name)!
        d.removePersistentDomain(forName: name)
        return d
    }

    @Test func defaultIsOffWhenNothingIsStored() {
        let d = freshDefaults()
        #expect(DockPresence.switcherDefault == false)
        #expect(DockPresence.showsInSwitcher(in: d) == false)
        // Reading must not write the default.
        #expect(d.object(forKey: DockPresence.switcherKey) == nil)
    }

    @Test func storedTrueWins() {
        let d = freshDefaults()
        d.set(true, forKey: DockPresence.switcherKey)
        #expect(DockPresence.showsInSwitcher(in: d) == true)
    }
}
