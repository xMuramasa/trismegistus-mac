import Foundation

/// One row of the window's Review list (#95): something waiting on Martin.
public struct ReviewItem: Sendable, Equatable, Identifiable {
    public enum Kind: Sendable, Hashable {
        /// A conversation's id: it opens in the popover.
        case conversation(String)
        /// A board item's `owner/repo#n`: it opens in the GitHub issue view.
        case issue(String)
        /// An agent's id: it opens in the agent detail.
        case run(String)
    }

    /// The row's state tag. Approval, Run, Failed and Done are the existing stickers; Check, Design and Decision wait
    /// on a look from Martin.
    public enum Tag: Sendable, Hashable { case approval, running, failed, done, check, design, decision }

    public let kind: Kind
    public let tag: Tag
    public let title: String
    /// The second line: `App · 401 messages · run in progress`, `trismegistus-mac#95 · P1`, `run_… · opus · 14 min`.
    public let line: String
    /// Newest first: a conversation's last activity, an item's `updated_at`, a run's end (its start while alive).
    public let date: Date

    public var id: String {
        switch kind {
        case .conversation(let id): "conversation:\(id)"
        case .issue(let ref): "issue:\(ref)"
        case .run(let id): "run:\(id)"
        }
    }
}

/// What waits on Martin, newest first (#95). Pure: the window feeds it the conversations (one per thread), the Work
/// board and the agents.
public enum ReviewList {
    /// A conversation as the list reads it: its overview and its unseen run mark.
    public typealias Conversation = (overview: SessionOverview, unseen: Unseen.Mark?)

    public static func items(conversations: [Conversation], board: [GitHubBoardItem], agents: [Agent]) -> [ReviewItem] {
        let rows = conversations.compactMap(conversation) + board.compactMap(issue) + runs(agents, board: board)
        // Ties keep a fixed order so the list doesn't shuffle between refreshes.
        return rows.sorted { $0.date != $1.date ? $0.date > $1.date : $0.id < $1.id }
    }

    /// Approval, Run or Failed; a run that finished fine unseen needs nothing and stays out.
    static func conversation(_ c: Conversation) -> ReviewItem? {
        let o = c.overview
        let tag: ReviewItem.Tag
        switch ConversationKind.Attention(isWaitingForApproval: o.isWaitingForApproval, isRunning: o.run != nil, unseen: c.unseen) {
        case .approval?: tag = .approval
        case .running?: tag = .running
        case .failed?: tag = .failed
        case .done?, nil: return nil
        }
        let words = switch tag {
        case .approval: "approval waiting"
        case .running: "run in progress"
        default: "run failed"
        }
        let count = o.info?.messageCount.map { "\($0) \($0 == 1 ? "message" : "messages")" }
        let title = [o.info?.title, o.info?.preview].compactMap { $0?.trimmingCharacters(in: .whitespacesAndNewlines) }
            .first { !$0.isEmpty } ?? "Untitled"
        return ReviewItem(kind: .conversation(o.id), tag: tag, title: title,
                          line: [ConversationKind(source: o.source).name, count, words].compactMap { $0 }.joined(separator: " · "),
                          date: o.lastActivity ?? o.info?.lastActive.map(Date.init(timeIntervalSince1970:)) ?? .distantPast)
    }

    /// Open items at Needs check, else labelled needs-design, else needs-decision: one row each.
    static func issue(_ item: GitHubBoardItem) -> ReviewItem? {
        guard item.state == "open" else { return nil }
        let labels = Set(item.labels.map { $0.lowercased() })
        let tag: ReviewItem.Tag
        if GitHubInbox.isNeedsCheck(item.status) {
            tag = .check
        } else if labels.contains("needs-design") {
            tag = .design
        } else if labels.contains("needs-decision") {
            tag = .decision
        } else {
            return nil
        }
        let ref = "\(GitHubInbox.shortName(item.repo))#\(item.number)"
        return ReviewItem(kind: .issue(item.id), tag: tag, title: item.title,
                          line: item.priority.isEmpty ? ref : "\(ref) · \(item.priority)", date: date(item.updatedAt))
    }

    /// Alive: Run; failed: Failed, unless its issue is closed on the board; finished with success while its issue is
    /// open on the board: Done. A retried issue counts only its newest run (an earlier failed attempt needs nothing once
    /// a retry runs or succeeded).
    static func runs(_ agents: [Agent], board: [GitHubBoardItem]) -> [ReviewItem] {
        let open = Set(board.filter { $0.state == "open" }.map(\.id))
        let closed = Set(board.filter { $0.state != "open" }.map(\.id))
        return agents.compactMap { agent in
            if let repo = agent.repo, let issue = agent.issue, Agent.run(on: repo, issue: issue, in: agents)?.id != agent.id { return nil }
            let ref = agent.repo.flatMap { repo in agent.issue.map { "\(repo)#\($0)" } }
            let tag: ReviewItem.Tag
            if agent.alive {
                tag = .running
            } else if agent.failed, !(ref.map(closed.contains) ?? false) {
                tag = .failed
            } else if agent.outcome == "success", let repo = agent.repo, let issue = agent.issue, open.contains("\(repo)#\(issue)") {
                tag = .done
            } else {
                return nil
            }
            let title = [agent.issueRef, agent.issueTitle].compactMap { $0 }.joined(separator: " ")
            let line = [agent.id, agent.model, agent.alive ? nil : agent.durationMs.map(duration)].compactMap { $0 }
            return ReviewItem(kind: .run(agent.id), tag: tag, title: agent.issueTitle == nil ? agent.title : title,
                              line: line.joined(separator: " · "), date: (agent.ended ?? agent.started) ?? .distantPast)
        }
    }

    /// `14 min`, `1 h 2 min`, `< 1 min`.
    static func duration(_ ms: Int) -> String {
        let minutes = ms / 60_000
        if minutes < 1 { return "< 1 min" }
        return minutes < 60 ? "\(minutes) min" : "\(minutes / 60) h \(minutes % 60) min"
    }

    static func date(_ text: String) -> Date {
        (try? Date.ISO8601FormatStyle(includingFractionalSeconds: true).parse(text)) ?? (try? Date.ISO8601FormatStyle().parse(text)) ?? .distantPast
    }
}
