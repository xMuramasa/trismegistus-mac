import SwiftUI
import TrismegistusKit
import TrismegistusUI

/// A chat pushed inside the popover: back chevron (‹ and esc), title with the rule, subtitle, `ChatView` below, and
/// the hint strip for the state. Never shows approval keys: approvals are click-only.
struct ChatPage: View {
    let sessionID: String
    let onBack: @MainActor () -> Void

    @Environment(AppModel.self) private var model
    /// Open in Hermes Desktop found no app for `hermes://`.
    @State private var desktopMissing = false

    /// The thread's newest part, which ChatView shows and sends to.
    private var id: String { model.store?.threadTip(of: sessionID) ?? sessionID }
    private var info: SessionInfo? { model.sessions.first { $0.id == id } }
    private var runID: String? { model.store?.sessions[id]?.run?.id ?? model.store?.overview[id]?.run?.id }

    private var hints: [(key: String, action: String)] {
        var hints: [(key: String, action: String)] = []
        if !SessionInfo.isReadOnly(id: id, info: info) { hints.append(("⌘↩", runID == nil ? "send" : "steer")) }
        if runID != nil { hints.append(("⌘.", "stop")) }
        hints.append(("esc", "back"))
        return hints
    }

    var body: some View {
        VStack(spacing: 0) {
            HStack(alignment: .top, spacing: Space.m) {
                EndfieldButton("Back", symbol: "chevron.left", kind: .quiet, iconOnly: true, shortcut: .cancelAction, action: onBack)
                VStack(alignment: .leading, spacing: Space.xxs) {
                    TitleRule(info.map(PopoverFormat.title) ?? "Session").lineLimit(1)
                    Text(PopoverFormat.subtitle(id, info: info, store: model.store)).typeRole(.monoSmall).foregroundStyle(Ink.text.secondary).lineLimit(1)
                }
                Spacer(minLength: 0)
                EndfieldButton("Open in Hermes Desktop", symbol: Symbol.openInDesktop, kind: .quiet, iconOnly: true) {
                    desktopMissing = !HermesDesktop.open(id)
                }
            }
            .padding(.horizontal, Space.l).padding(.vertical, Space.m)
            if desktopMissing {
                Notice(title: "Hermes Desktop", message: HermesDesktop.notInstalled, isError: true) {
                    EndfieldButton("Dismiss", symbol: Symbol.close, kind: .quiet, iconOnly: true) { desktopMissing = false }
                }
                .padding(.horizontal, Space.l).padding(.bottom, Space.s)
            }
            ChatView(sessionID: sessionID)
            KeyHintStrip(hints)
        }
    }
}

extension PopoverFormat {
    /// Under a chat's title (the popover's chat page, the window's conversation header): `Trismegistus · run 7f3a ·
    /// started 23:46` while a run is active, else `Trismegistus · 12 messages`.
    @MainActor static func subtitle(_ id: String, info: SessionInfo?, store: SessionStore?) -> String {
        var parts = [sourceName(info?.source)]
        let overviewRun = store?.overview[id]?.run
        if let runID = store?.sessions[id]?.run?.id ?? overviewRun?.id {
            parts.append("run \(RunID.short(runID))")
            if let started = overviewRun?.startedAt {
                parts.append("started " + started.formatted(.clock.hour(.twoDigits(amPM: .omitted)).minute(.twoDigits)))
            }
        } else if let count = info?.messageCount {
            parts.append("\(count) \(count == 1 ? "message" : "messages")")
        }
        return parts.joined(separator: " · ")
    }
}
