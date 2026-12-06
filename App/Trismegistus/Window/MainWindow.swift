import SwiftUI
import TrismegistusKit
import TrismegistusUI

/// The window in three columns (#68, design 13 #a2): the floating section panel (the three sections, the Chats group
/// with the kinds, the paired device), the list column of the current section, and its detail. There is no top bar: the
/// window's buttons sit in the panel, the device row holds the link, each detail header the Settings button. The panel's
/// toggle, the View menu and ⌃⌘S hide and show it. Each section keeps its own selection.
struct MainWindow: View {
    @Environment(AppModel.self) private var model
    @Environment(\.openSettings) private var openSettings
    @AppStorage("window.section") private var section = WindowSection.chat
    @AppStorage(WindowSection.chat.selectionKey) private var selectedSession = ""
    @AppStorage(WindowSection.github.selectionKey) private var selectedIssue = ""
    @AppStorage(WindowSection.agents.selectionKey) private var selectedAgent = ""
    /// Chat's kind (App, Telegram, Terminal, One-shots, Cron, a source, All), shared with the popover.
    @AppStorage("chat.kind") private var chatKind = ConversationKind.app
    @AppStorage("window.sidebarShown") private var panelShown = true
    @AppStorage("window.listWidth") private var listWidth = Double(Size.listColumn.default)
    @AppStorage("window.chatsOpen") private var chatsOpen = true
    /// Read by Settings: open its Unpair confirmation (the device row's Unpair).
    @AppStorage("settings.confirmUnpair") private var confirmUnpair = false
    @FocusState private var filterFocused: Bool
    /// ⌘F's bar on the open conversation (#76), nil while closed.
    @State private var find: FindRequest?
    @FocusState private var findFocused: Bool

    /// A stored selection as the lists take it: `""` is none.
    private func optional(_ value: Binding<String>) -> Binding<String?> {
        Binding(get: { value.wrappedValue.isEmpty ? nil : value.wrappedValue }, set: { value.wrappedValue = $0 ?? "" })
    }

    private var chatSelection: Binding<String?> { optional($selectedSession) }

    /// A notification's chat, or a conversation opened from GitHub or Agents.
    private var opening: Binding<String?> {
        Binding(get: { chatSelection.wrappedValue }, set: { $0.map(open) })
    }

    private func open(_ id: String) { open(id, source: nil) }

    /// `source`: the kind to switch to when the conversation isn't listed (a search hit knows its own).
    private func open(_ id: String, source: String?) {
        section = .chat
        selectedSession = id
        // The kind of the thread's newest part (the row shown); All stays All, and an unlisted id leaves the kind alone.
        let tip = model.store?.threadTip(of: id) ?? id
        let listed = model.sessions.first { $0.id == tip }
        if chatKind != .all, listed != nil || source != nil { chatKind = ConversationKind(source: listed?.source ?? source) }
    }

    /// A message hit from the list (#76, design 18c): its conversation, switching the kind as the filter's "elsewhere" row
    /// does, scrolled to the message with the find bar on the query and its current match there.
    private func openHit(_ hit: SearchHit, query: String) {
        open(hit.sessionID, source: hit.sessionSource)
        find = FindRequest(sessionID: hit.sessionID, query: query, hit: hit.messageID)
        findFocused = true
    }

    /// ⌘F: opens the bar on the open conversation, or focuses it.
    private func findInConversation() {
        guard section == .chat, let id = chatSelection.wrappedValue else { return }
        if find?.sessionID != id { find = FindRequest(sessionID: id, query: "") }
        findFocused = true
    }

    var body: some View {
        WindowColumns(isPanelShown: $panelShown, listWidth: $listWidth) {
            panel
        } list: {
            list.environment(\.revealPanel, panelShown ? nil : PanelReveal(togglePanel))
        } detail: {
            detail
        }
        // The contour ground under the panel and the frosted list (#69).
        .background(EndfieldBackdrop())
        .ignoresSafeArea()
        .endfieldPaper()
        .background(TrafficLights(origin: lights))
        .selectsChatFromNotifications(model.notifications, selection: opening)
        .shows(section == .chat ? chatSelection.wrappedValue : nil, in: .window)
        .focusedSceneValue(\.sidebar, SidebarActions(isShown: panelShown, toggle: togglePanel, find: { filterFocused = true },
                                                     section: section, select: { section = $0 },
                                                     findInConversation: section == .chat && chatSelection.wrappedValue != nil ? findInConversation : nil))
        // Another conversation closes the bar and its marks (a hit's own conversation keeps it: it set both).
        .onChange(of: selectedSession) { _, id in if find?.sessionID != id { find = nil } }
        .frame(minWidth: Size.windowMin.width, minHeight: Size.windowMin.height)
        .background(WindowFrameMemory(name: "TrismegistusMainWindow"))
        .onAppear {
            // Before sections the side views were selections in Chat's key (`trismegistus.github`, …).
            if let old = WindowSection.allCases.first(where: { selectedSession == "trismegistus.\($0.rawValue)" }) {
                section = old
                selectedSession = ""
            }
        }
    }

    /// The window's buttons: centred in the panel's top row, 12 pt in from its edge; with the panel hidden, in the list
    /// header's leading corner.
    private var lights: CGPoint {
        panelShown
            ? CGPoint(x: Space.s + Space.s + Space.m, y: Space.s + Space.s + Size.rowCompact / 2)
            : CGPoint(x: Space.l, y: Size.sidebarHead / 2)
    }

    private var panel: some View {
        let summary = ConversationSidebar.summary(ConversationSidebar.listing(model), store: model.store)
        let kind = summary.resolving(chatKind)
        return SectionPanel(
            section: $section, badges: badges(summary), kinds: (ConversationKind.tabs + summary.more).map { ChatKindTabs.chip($0, summary: summary) },
            kind: kind.rawValue,
            onKind: { id in
                if let picked = ConversationKind(rawValue: id) { chatKind = picked }
                section = .chat
            },
            chatsOpen: $chatsOpen, device: device,
            version: "v" + (Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "dev"),
            onToggle: togglePanel
        ) {
            SettingsLink { Text("Settings…") }
            Button("Unpair…") {
                confirmUnpair = true
                openSettings()
            }
        }
    }

    /// Chat: the strongest state among its conversations; GitHub: Needs check; Agents: running.
    private func badges(_ summary: ConversationKind.Summary) -> [WindowSection: PanelBadge] {
        var badges: [WindowSection: PanelBadge] = [:]
        if let attention = summary.total.attention { badges[.chat] = .mark(ChatKindTabs.mark(attention)) }
        if let n = model.github?.board?.needsCheckCount, n > 0 { badges[.github] = .count(n) }
        if let n = model.agents?.runningCount, n > 0 { badges[.agents] = .count(n) }
        return badges
    }

    private var device: DeviceStatus {
        let host = model.relayURL.host() ?? ""
        let (state, detail): (LinkState, String) = switch model.connection {
        case .connected: (.linked, host)
        case .connecting, .reconnecting: (.reconnecting, host)
        case .disconnected: (.offline, "not connected")
        case .authFailed: (.offline, "token refused")
        }
        return DeviceStatus(name: model.deviceName ?? "not paired", state: state, detail: detail)
    }

    @ViewBuilder private var list: some View {
        switch section {
        case .chat: ConversationSidebar(selection: chatSelection, filterFocus: $filterFocused, onOpenHit: openHit)
        case .github: GitHubSidebar(selection: optional($selectedIssue), filterFocus: $filterFocused)
        case .agents: AgentsSidebar(selection: optional($selectedAgent), filterFocus: $filterFocused)
        }
    }

    @ViewBuilder private var detail: some View {
        switch section {
        case .chat:
            VStack(spacing: 0) {
                if let id = chatSelection.wrappedValue {
                    ConversationHeader(sessionID: id)
                    ChatView(sessionID: id, compact: false, find: $find, findFocus: $findFocused)
                } else {
                    Text("No conversation selected").typeRole(.caption).foregroundStyle(Ink.text.muted)
                        .padding(Space.s).background(Ink.surface.window)
                        .frame(maxWidth: .infinity, maxHeight: .infinity).background(EndfieldBackdrop())
                }
            }
        default: sectionDetail.environment(\.hairlineControls, true)
        }
    }

    /// The details outside Chat take the thin-edged controls whole (#69); Chat's transcript and composer keep #68's.
    @ViewBuilder private var sectionDetail: some View {
        switch section {
        case .github: GitHubView(selection: optional($selectedIssue).wrappedValue, onOpen: open)
        case .agents: AgentsView(selection: optional($selectedAgent), onOpen: open)
        case .chat: EmptyView()
        }
    }

    private func togglePanel() {
        withAnimation(Motion.panel) { panelShown.toggle() }
    }

}

/// The detail header's Settings button.
struct DetailTools: View {
    var body: some View { WindowTools() }
}

/// What the window's View menu items act on, from the key main window.
struct SidebarActions {
    let isShown: Bool
    let toggle: @MainActor () -> Void
    let find: @MainActor () -> Void
    let section: WindowSection
    let select: @MainActor (WindowSection) -> Void
    /// ⌘F (#76); nil with no conversation open in Chat.
    let findInConversation: (@MainActor () -> Void)?
}

extension FocusedValues {
    @Entry var sidebar: SidebarActions?
}

/// View menu: the three sections (⌘1…⌘3), show or hide the section panel (⌃⌘S, the system's key for a sidebar) and ⌘K
/// for the current section's filter. Edit menu: ⌘F, find in the open conversation
/// (#76; before the text system's Find items, so it comes first). Disabled unless the main window is key.
struct SidebarMenuCommands: Commands {
    @FocusedValue(\.sidebar) private var sidebar

    var body: some Commands {
        CommandGroup(before: .textEditing) {
            Button("Find in Conversation") { sidebar?.findInConversation?() }
                .keyboardShortcut("f")
                .disabled(sidebar?.findInConversation == nil)
        }
        CommandGroup(before: .sidebar) {
            ForEach(WindowSection.allCases) { section in
                Toggle(section.title, isOn: Binding(get: { sidebar?.section == section }, set: { _ in sidebar?.select(section) }))
                    .keyboardShortcut(section.key)
                    .disabled(sidebar == nil)
            }
            Divider()
            Button(sidebar?.isShown == false ? "Show Sidebar" : "Hide Sidebar") { sidebar?.toggle() }
                .keyboardShortcut("s", modifiers: [.control, .command])
                .disabled(sidebar == nil)
            Button("Find in List") { sidebar?.find() }
                .keyboardShortcut("k")
                .disabled(sidebar == nil)
        }
    }
}

/// Saves and restores the window's frame under `name` (the SwiftUI `Window` scene doesn't promise to).
private struct WindowFrameMemory: NSViewRepresentable {
    let name: String

    func makeNSView(context: Context) -> NSView {
        let view = NSView()
        Task { @MainActor [weak view] in
            guard let window = view?.window else { return }
            window.setFrameUsingName(name)
            window.setFrameAutosaveName(name)
        }
        return view
    }

    func updateNSView(_ view: NSView, context: Context) {}
}
