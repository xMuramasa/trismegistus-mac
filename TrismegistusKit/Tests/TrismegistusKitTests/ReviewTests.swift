import Foundation
import Testing
@testable import TrismegistusKit

/// The window's Review list (#95): what waits on Martin, by kind, newest first.
@Suite struct ReviewTests {
    let t0 = Date(timeIntervalSince1970: 1_796_500_000)

    func conversation(_ id: String, at offset: TimeInterval, approval: Bool = false, running: Bool = false,
                      unseen: Unseen.Mark? = nil) -> ReviewList.Conversation {
        var o = SessionOverview(id: id, info: SessionInfo(id: id, source: "api_server", title: "Chat \(id)",
                                                          lastActive: t0.addingTimeInterval(offset).timeIntervalSince1970, messageCount: 401))
        if running || approval { o.run = SessionOverview.Run(id: "run_\(id)", status: approval ? .waitingForApproval : .running, startedAt: t0) }
        return (o, unseen)
    }

    func item(_ number: Int, status: String = "Todo", labels: [String] = [], state: String = "open", updated: String = "2026-12-06T10:00:00Z",
              priority: String = "P1") throws -> GitHubBoardItem {
        let json = #"{"repo":"xMuramasa/trismegistus-mac","number":\#(number),"title":"Issue \#(number)","state":"\#(state)","status":"\#(status)","priority":"\#(priority)","labels":\#(labels),"updated_at":"\#(updated)","url":"u"}"#
        return try JSONDecoder().decode(GitHubBoardItem.self, from: Data(json.utf8))
    }

    func agent(_ id: String, issue: Int? = 91, alive: Bool = false, outcome: String? = nil, started: TimeInterval = 0,
               ended: TimeInterval? = nil) throws -> Agent {
        var fields = [#""id":"\#(id)""#, #""kind":"delegate""#, #""title":"\#(id)""#, #""alive":\#(alive)"#, #""model":"opus""#,
                      #""started_at":\#(t0.timeIntervalSince1970 + started)"#, #""duration_ms":840000"#]
        if let outcome { fields.append(#""outcome":"\#(outcome)""#) }
        if let ended { fields.append(#""ended_at":\#(t0.timeIntervalSince1970 + ended)"#) }
        if let issue { fields += [#""repo":"xMuramasa/trismegistus-mac""#, #""issue":\#(issue)"#, #""issue_title":"Remove the drawer""#] }
        return try JSONDecoder().decode(Agent.self, from: Data("{\(fields.joined(separator: ","))}".utf8))
    }

    func tags(_ items: [ReviewItem]) -> [ReviewItem.Tag] { items.map(\.tag) }

    @Test func conversationsWaitingAreListedButNotDoneOnes() {
        let items = ReviewList.items(conversations: [
            conversation("a", at: 1, approval: true), conversation("r", at: 2, running: true),
            conversation("f", at: 3, unseen: .failed), conversation("d", at: 4, unseen: .done), conversation("q", at: 5),
        ], board: [], agents: [])
        #expect(items.map(\.kind) == [.conversation("f"), .conversation("r"), .conversation("a")])
        #expect(tags(items) == [.failed, .running, .approval])
        #expect(items[1].line == "App · 401 messages · run in progress")
        #expect(items[1].title == "Chat r")
        #expect(items[0].date == t0.addingTimeInterval(3))
    }

    @Test func openBoardItemsAtCheckDesignOrDecision() throws {
        let items = ReviewList.items(conversations: [], board: [
            try item(1, status: "Needs check", updated: "2026-12-06T10:00:01Z"),
            try item(2, labels: ["needs-design"], updated: "2026-12-06T10:00:02Z"),
            try item(3, labels: ["needs-decision"], updated: "2026-12-06T10:00:03Z"),
            try item(4, labels: ["bug"]),
            try item(5, status: "Needs check", state: "closed"),
            try item(6, labels: ["needs-design"], state: "closed"),
        ], agents: [])
        #expect(tags(items) == [.decision, .design, .check])
        #expect(items.map(\.kind) == [.issue("xMuramasa/trismegistus-mac#3"), .issue("xMuramasa/trismegistus-mac#2"),
                                      .issue("xMuramasa/trismegistus-mac#1")])
        #expect(items[2].line == "trismegistus-mac#1 · P1")
        #expect(items[2].date == ReviewList.date("2026-12-06T10:00:01Z"))
    }

    @Test func checkWinsOverDesignOverDecision() throws {
        let both = ["needs-decision", "needs-design"]
        let items = ReviewList.items(conversations: [], board: [
            try item(1, status: "Needs check", labels: both), try item(2, labels: both), try item(3, labels: ["needs-decision"], priority: ""),
        ], agents: [])
        #expect(Dictionary(uniqueKeysWithValues: items.map { ($0.kind, $0.tag) }) == [
            .issue("xMuramasa/trismegistus-mac#1"): .check, .issue("xMuramasa/trismegistus-mac#2"): .design,
            .issue("xMuramasa/trismegistus-mac#3"): .decision,
        ])
        #expect(items.first { $0.kind == .issue("xMuramasa/trismegistus-mac#3") }?.line == "trismegistus-mac#3")
    }

    @Test func runsAliveFailedOrDoneOnAnOpenIssue() throws {
        let board = [try item(91), try item(92, state: "closed"), try item(95, state: "closed")]
        let items = ReviewList.items(conversations: [], board: board, agents: [
            try agent("run_alive", issue: 80, alive: true, started: 10),
            try agent("run_failed", issue: 81, outcome: "error_max_turns", ended: 20),
            try agent("run_done_open", issue: 91, outcome: "success", ended: 30),
            try agent("run_done_closed", issue: 92, outcome: "success", ended: 40),
            try agent("run_done_unknown", issue: 93, outcome: "success", ended: 50),
            try agent("run_killed", issue: 94, ended: 60),
            try agent("run_failed_closed", issue: 95, outcome: "error_during_execution", ended: 65),
            try agent("proc_1", issue: nil, outcome: "success", ended: 70),
        ])
        #expect(items.map(\.kind) == [.run("run_done_open"), .run("run_failed"), .run("run_alive")])
        #expect(tags(items) == [.done, .failed, .running])
        #expect(items[0].line == "run_done_open · opus · 14 min")
        #expect(items[0].title == "trismegistus-mac#91 Remove the drawer")
        #expect(items[0].date == t0.addingTimeInterval(30))
        // While alive: no duration yet, and the start is its time.
        #expect(items[2].line == "run_alive · opus")
        #expect(items[2].date == t0.addingTimeInterval(10))
    }

    @Test func aRetriedIssueCountsOnlyItsNewestRun() throws {
        let items = ReviewList.items(conversations: [], board: [try item(91)], agents: [
            try agent("run_x-attempt1", outcome: "error_during_execution", started: 0, ended: 5),
            try agent("run_x", alive: true, started: 10),
        ])
        #expect(items.map(\.kind) == [.run("run_x")])
    }

    @Test func everyKindTogetherNewestFirst() throws {
        let items = ReviewList.items(
            conversations: [conversation("c", at: 100, approval: true)],
            board: [try item(1, status: "Needs check", updated: "2026-12-01T00:00:00Z")],
            agents: [try agent("run_a", issue: nil, alive: true, started: 50)])
        #expect(items.map(\.kind) == [.conversation("c"), .run("run_a"), .issue("xMuramasa/trismegistus-mac#1")])
    }

    @Test func durationsRead() {
        #expect(ReviewList.duration(30_000) == "< 1 min")
        #expect(ReviewList.duration(840_000) == "14 min")
        #expect(ReviewList.duration(3_720_000) == "1 h 2 min")
    }
}
