import Foundation
import Testing
@testable import ClaudeMacKit

private let hour = 500_000
private let now = Date(timeIntervalSince1970: Double(hour * 3600 + 1800))
private func cost(_ hours: [AppCost.Hour]) -> AppCost { AppCost(id: "a", name: "A", cpu: 0, mem: 1, hours: hours) }

@Test func costCountsOnlyTheTimeTheAppRan() {
    let c = cost([.init(h: hour - 5, c: 36, w: 9, s: 3600), .init(h: hour, c: 0, w: 0, s: 0)])
    #expect(c.day == 0.01 && c.widget == 0.0025 && !c.isHeavy)
    #expect(cost([]).day == 0)
    var closed = c
    closed.mem = 0
    #expect(c.line == "1.0% \u{00B7} 1 MB" && closed.line == "1.0%", "an app that was closed at the last look has no 0 MB")
    #expect(cost([.init(h: hour, c: 200, w: 0, s: 3600)]).isHeavy && !cost([.init(h: hour, c: 100, w: 0, s: 600)]).isHeavy)
    let bars = c.bars(now: now)
    #expect(bars.count == 24 && bars[18] == 0.01 && bars[23] == nil && bars[0] == nil)
}

@Test func percentsReadWell() {
    #expect([0, 0.00001, 0.0004, 0.003, 0.118, 1.5].map(AppCost.percent) == ["0.0%", "<0.01%", "0.04%", "0.3%", "12%", "150%"])
    #expect(AppCost.percent(1e20).hasSuffix("%"), "a figure no Mac can reach is drawn, not a crash")
}

@Test func anOldCostIsNotHandedOutAsNew() throws {
    let folder = FileManager.default.temporaryDirectory.appendingPathComponent("cost-\(UUID().uuidString)")
    try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
    defer { try? FileManager.default.removeItem(at: folder) }
    #expect(AppCost.Sheet.read(from: folder, now: now) == nil)
    let sheet = AppCost.Sheet(at: Int(now.timeIntervalSince1970), apps: [cost([])])
    try JSONEncoder().encode(sheet).write(to: folder.appendingPathComponent("cost.json"))
    #expect(AppCost.Sheet.read(from: folder, now: now)?["a"]?.mem == 1)
    #expect(AppCost.Sheet.read(from: folder, now: now.addingTimeInterval(600)) == nil)
}
