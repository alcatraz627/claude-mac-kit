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
