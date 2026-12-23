import Foundation
import Testing
@testable import ClaudeMacKit

/// The two parts that deal with other processes: commands, and a second copy of the app.
struct ProcessTests {
    private func sh(_ line: String, limit: TimeInterval = 5, input: Data? = nil) -> KitCommand.Answer {
        KitCommand.run("/bin/sh", ["-c", line], limit: limit, input: input)
    }

    @Test func aCommandAnswersInFull() {
        let a = sh("head -c 300000 /dev/zero; echo why >&2; exit 3")
        #expect(a.out.count == 300_000 && a.complaint == "why\n" && a.status == 3 && !a.ok)
        #expect(sh("cat", input: Data(repeating: 65, count: 200_000)).out.count == 200_000)
        #expect(!KitCommand.run("/no/such/thing", [], limit: 1).started)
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
}
