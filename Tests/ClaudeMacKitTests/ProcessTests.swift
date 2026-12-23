import Foundation
import Testing
@testable import ClaudeMacKit

/// The two parts that deal with other processes: commands, and a second copy of the app.
@Suite(.serialized) struct ProcessTests {
    private func sh(_ line: String, limit: TimeInterval = 5, input: Data? = nil) -> KitCommand.Answer {
        KitCommand.run("/bin/sh", ["-c", line], limit: limit, input: input)
    }

    @Test func aCommandAnswersInFull() {
        let a = sh("head -c 300000 /dev/zero; echo why >&2; exit 3")
        #expect(a.out.count == 300_000 && a.complaint == "why\n" && a.status == 3 && !a.ok)
        #expect(sh("cat", input: Data(repeating: 65, count: 200_000)).out.count == 200_000)
        #expect(!KitCommand.run("/no/such/thing", [], limit: 1).started)
    }

    @Test func oneThatSaysNothingStillGetsAllItsInput() throws {
        let file = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: file) }
        #expect(sh("exec >'\(file.path)' 2>/dev/null; sleep 0.3; cat", input: Data(repeating: 65, count: 1_000_000)).ok)
        #expect(try Data(contentsOf: file).count == 1_000_000)
        // One that reads none of it still meets its limit.
        #expect(sh("exec >&- 2>&-; sleep 5", limit: 0.5, input: Data(repeating: 65, count: 1_000_000)).timedOut)
    }

    @Test func aCommandNeverPassesItsLimit() {
        let began = Date()
        #expect(sh("trap '' TERM; while :; do sleep 0.1; done", limit: 0.5).timedOut)
        #expect(sh("yes", limit: 0.5).timedOut)
        #expect(Date().timeIntervalSince(began) < 4)
    }

    @Test func oneThatLeavesAHelperBehindIsFinished() {
        let began = Date(), a = sh("sleep 20 & echo done", limit: 10)
        #expect(a.ok && a.text == "done\n" && Date().timeIntervalSince(began) < 3)
    }

    @Test func aSecondCopyIsTurnedAway() throws {
        let folder = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: folder) }
        #expect(SingleInstance.claim(in: folder, id: "test.kit"))
        // A helper the app started does not keep the lock when the app has gone.
        let helper = Process()
        helper.executableURL = URL(fileURLWithPath: "/bin/sleep")
        helper.arguments = ["20"]
        try helper.run()
        defer { helper.terminate() }
        #expect(!SingleInstance.claim(in: folder, id: "test.kit"))
        SingleInstance.release()
        #expect(SingleInstance.claim(in: folder, id: "test.kit"))
        SingleInstance.release()
    }

    @Test @MainActor func aCopyOpenedWhileTheFirstWasStartingIsStillShown() async throws {
        let folder = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString), id = "test.kit.\(UUID().uuidString)"
        defer { try? FileManager.default.removeItem(at: folder); SingleInstance.release() }
        var shown = 0
        #expect(SingleInstance.claim(in: folder, id: id))
        #expect(!SingleInstance.claim(in: folder, id: id))
        SingleInstance.whenAsked(id: id) { shown += 1 }
        for _ in 0..<40 where shown == 0 { try await Task.sleep(nanoseconds: 50_000_000) }
        #expect(shown == 1)
        // The next run was asked by nobody.
        SingleInstance.release()
        shown = 0
        #expect(SingleInstance.claim(in: folder, id: id))
        SingleInstance.whenAsked(id: id) { shown += 1 }
        try await Task.sleep(nanoseconds: 300_000_000)
        #expect(shown == 0)
    }

    /// Only a widget program started before its file was replaced is outdated.
    @Test @MainActor func aWidgetStartedJustAfterTheUpdateIsLeftAlone() throws {
        let p = Process()
        p.executableURL = URL(fileURLWithPath: "/bin/sleep")
        p.arguments = ["20"]
        try p.run()
        defer { p.terminate() }
        let started = try #require(WidgetHost.started(p.processIdentifier))
        #expect(abs(started.timeIntervalSinceNow) < 5)
        #expect(started.timeIntervalSince1970 != started.timeIntervalSince1970.rounded(.down), "the part of a second counts")
        #expect(!WidgetHost.isOutdated(p.processIdentifier, ["/bin/sleep": started.addingTimeInterval(-0.001)]))
        #expect(WidgetHost.isOutdated(p.processIdentifier, ["/bin/sleep": started.addingTimeInterval(0.001)]))
        #expect(!WidgetHost.isOutdated(p.processIdentifier, ["/bin/cat": .distantFuture]))
    }

    /// Nothing here has a widget extension, so macOS cannot say, and that is not "none".
    @Test @MainActor func notKnowingWhichWidgetsArePlacedIsNotNone() {
        struct Unknown: Error {}
        #expect(WidgetHost.kinds(Result<[String], Error>.failure(Unknown())) { $0 } == nil)
        #expect(WidgetHost.kinds(Result<[String], Error>.success([])) { $0 } == [])
        #expect(WidgetHost.kinds(Result<[String], Error>.success(["day", "day"])) { $0 } == ["day"])
    }
}
