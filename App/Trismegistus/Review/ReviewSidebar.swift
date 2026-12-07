import SwiftUI
import TrismegistusKit
import TrismegistusUI

/// The Review section's list column (#95, design 95b): `REVIEW // n`, the filter, then `// Waiting on you` over what
/// waits on Martin (`ReviewList`), newest first. A conversation row opens its chat in the popover and leaves the
/// window's selection (and so its detail) as it was; an issue or a run is selected and shows in the detail.
struct ReviewSidebar: View {
    @Binding var selection: String?
    var filterFocus: FocusState<Bool>.Binding

    @Environment(AppModel.self) private var model
    @State private var filter = ""

    /// What waits on Martin now: the conversations (one per thread), the Work board and the agents.
    @MainActor static func items(_ model: AppModel) -> [ReviewItem] {
        guard let store = model.store else { return [] }
        let conversations = SessionListing.threads(model.sessions, id: \.id, links: store.links)
            .compactMap { store.overview[$0.id] }
            .map { (overview: $0, unseen: store.unseenMark($0.id)) }
        return ReviewList.items(conversations: conversations, board: model.github?.board?.items ?? [], agents: model.agents?.agents ?? [])
    }

    var body: some View {
        let needle = filter.trimmingCharacters(in: .whitespaces)
        let all = Self.items(model)
        let items = all.filter { needle.isEmpty || $0.title.localizedCaseInsensitiveContains(needle) || $0.line.localizedCaseInsensitiveContains(needle) }
        VStack(spacing: 0) {
            SidebarHeader(title: "Review // \(all.count)", prompt: "Filter", filter: $filter, focus: filterFocus) {
                if let github = model.github {
                    EndfieldButton("Refresh", symbol: Symbol.retry, kind: .quiet, iconOnly: true) {
                        Task {
                            await github.refresh()
                            await model.agents?.refresh()
                        }
                    }
                }
            }
            // An empty Review says so in the detail (`ReviewEmpty`).
            if model.store == nil {
                SidebarNote(text: "Not connected.")
            } else if items.isEmpty, !all.isEmpty {
                SidebarNote(text: "Nothing waiting matches")
            }
            List(selection: picking) {
                if !items.isEmpty {
                    SectionHead(title: "Waiting on you", count: items.count).sidebarRow()
                }
                ForEach(items) { item in
                    TimelineView(.periodic(from: .now, by: 30)) { context in
                        ReviewRow(avatar: avatar(item), title: item.title, time: Self.time(item.date, now: context.date), line: item.line,
                                  mark: Self.mark(item.tag), isSelected: selection == item.id)
                    }
                    .tag(item.id).sidebarRow()
                }
            }
            .sidebarList()
        }
        // The board loads once per connection here too: the window opens on Review, before GitHub is ever shown.
        .task(id: model.github.map { ObjectIdentifier($0) }) { await model.github?.refresh() }
    }

    /// The list's selection: a conversation opens in the popover instead of being selected.
    private var picking: Binding<String?> {
        Binding(get: { selection }, set: { id in
            guard let id else {
                selection = nil
                return
            }
            if let conversation = Self.conversation(id) { PopoverChat.open(conversation, model: model) } else { selection = id }
        })
    }

    /// The conversation id of a Review row's id (`conversation:<id>`).
    static func conversation(_ itemID: String) -> String? {
        itemID.hasPrefix("conversation:") ? String(itemID.dropFirst("conversation:".count)) : nil
    }

    private func avatar(_ item: ReviewItem) -> ReviewAvatar {
        switch item.kind {
        case .conversation(let id): .source(PopoverFormat.source(model.store?.overview[id]?.source))
        case .issue: .github
        case .run: .agents
        }
    }

    static func mark(_ tag: ReviewItem.Tag) -> ReviewMark {
        switch tag {
        case .approval: .state(.approval)
        case .running: .state(.running)
        case .failed: .state(.failed)
        case .done: .state(.done)
        case .check: .wait(.check)
        case .design: .wait(.design)
        case .decision: .wait(.decision)
        }
    }

    /// `15:44` today, `Tue` this week, `6 d` before; nothing for an unknown time.
    static func time(_ date: Date, now: Date) -> String {
        guard date != .distantPast else { return "" }
        let calendar = Calendar.current
        let days = calendar.dateComponents([.day], from: calendar.startOfDay(for: date), to: calendar.startOfDay(for: now)).day ?? 0
        switch days {
        case ...0: return date.formatted(.clock.hour(.twoDigits(amPM: .omitted)).minute(.twoDigits))
        case 1...5: return date.formatted(.clock.weekday(.abbreviated))
        default: return "\(days) d"
        }
    }
}

/// Review's detail: the selected issue (the GitHub issue view) or run (the agent detail); nothing selected, the empty
/// state of design 95a's detail.
struct ReviewDetail: View {
    let selection: String?
    let onOpen: (String) -> Void

    @Environment(AppModel.self) private var model

    var body: some View {
        Group {
            if let id = selection, id.hasPrefix("issue:") {
                GitHubView(selection: String(id.dropFirst("issue:".count)), onOpen: onOpen)
            } else if let id = selection, id.hasPrefix("run:"), let board = model.agents,
                      let agent = board.agents.first(where: { "run:\($0.id)" == id }) {
                AgentDetail(agent: agent, board: board, onOpen: onOpen).id(agent.id)
            } else if selection == nil, ReviewSidebar.items(model).isEmpty {
                ReviewEmpty()
            } else {
                SectionEmpty(symbol: WindowSection.review.symbol, text: "Nothing selected")
            }
        }
        .background(Ink.surface.window)
    }
}
