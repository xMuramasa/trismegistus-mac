import SwiftUI
import TrismegistusKit
import TrismegistusUI

/// Names, times and labels the popover shows for a session.
enum PopoverFormat {
    static func title(_ info: SessionInfo) -> String {
        for candidate in [info.title, info.preview] {
            if let text = candidate?.trimmingCharacters(in: .whitespacesAndNewlines), !text.isEmpty { return text }
        }
        return "Untitled"
    }

    static func source(_ raw: String?) -> SessionSource {
        switch raw {
        case "api_server": .trismegistus
        case "telegram": .telegram
        case "cron": .cron
        default: .cli
        }
    }

    static func sourceName(_ raw: String?) -> String {
        switch source(raw) {
        case .trismegistus: "Trismegistus"
        case .telegram: "Telegram"
        case .cron: "Cron"
        case .cli: "CLI"
        }
    }

    /// "now", "3 min", "2 h", "yesterday", "5 d".
    static func ago(_ date: Date?, now: Date) -> String {
        guard let date else { return "—" }
        let s = max(0, Int(now.timeIntervalSince(date)))
        switch s {
        case ..<60: return "now"
        case ..<3600: return "\(s / 60) min"
        case ..<86400: return "\(s / 3600) h"
        case ..<172_800: return "yesterday"
        default: return "\(s / 86400) d"
        }
    }

    /// "00:42".
    static func elapsed(since start: Date, now: Date) -> String {
        let s = max(0, Int(now.timeIntervalSince(start)))
        return String(format: "%02d:%02d", s / 60, s % 60)
    }
}

extension Symbol {
    /// Open in Hermes Desktop (#95): a square with an arrow out.
    static let openInDesktop = "arrow.up.forward.square"
}

/// Hermes Desktop, the workbench (#95): it opens a conversation from `hermes://open/<session id>` and continues it.
enum HermesDesktop {
    static let notInstalled = "Hermes Desktop isn't installed"

    /// False when no app handles `hermes://` (asked first, so macOS shows no dialog of its own).
    @MainActor static func open(_ sessionID: String) -> Bool {
        var allowed = CharacterSet.urlPathAllowed
        allowed.remove("/")
        guard let id = sessionID.addingPercentEncoding(withAllowedCharacters: allowed), let url = URL(string: "hermes://open/\(id)"),
              NSWorkspace.shared.urlForApplication(toOpen: url) != nil else { return false }
        return NSWorkspace.shared.open(url)
    }
}

/// Shows a conversation in the menu bar popover from elsewhere (#95: Review's conversation rows, GitHub's and Agents'
/// conversation buttons, a clicked notification). `MenuBarExtra` has no API to open its window, so this sets the chat
/// the popover takes on open (`AppModel.popoverChat`) and clicks the status item's button.
/// shortcut: finds `NSStatusBarButton` inside AppKit's private `NSStatusBarWindow` and reads its highlight as "the
/// popover is open"; if a macOS update hides either, the chat opens in Hermes Desktop instead (the fallback below).
@MainActor enum PopoverChat {
    static func open(_ sessionID: String, model: AppModel) {
        guard let button = statusButton() else {
            if !HermesDesktop.open(sessionID) { model.popoverChat = sessionID } // shown whenever the popover next opens
            return
        }
        model.popoverChat = sessionID
        // A click on the open popover would close it; open, it takes the chat from `popoverChat` itself.
        if !button.isHighlighted { button.performClick(nil) }
    }

    private static func statusButton() -> NSStatusBarButton? {
        NSApp.windows.lazy.filter { $0.className == "NSStatusBarWindow" }.compactMap { button(in: $0.contentView) }.first
    }

    private static func button(in view: NSView?) -> NSStatusBarButton? {
        guard let view else { return nil }
        if let button = view as? NSStatusBarButton { return button }
        return view.subviews.lazy.compactMap { button(in: $0) }.first
    }
}

/// The last attempt number the client reported, kept through `.connecting` (0: the first connect since launch).
struct Reconnect {
    private(set) var attempt = 0

    mutating func observe(_ state: RelayClient.ConnectionState) {
        switch state {
        case .reconnecting(let n, _): attempt = n
        case .connecting: break
        case .disconnected, .connected, .authFailed: attempt = 0
        }
    }
}

/// A strip under the header: yellow edge, caps title, one line of text, an optional trailing view.
struct Notice<Trailing: View>: View {
    let title: String
    let message: String
    var isError = false
    @ViewBuilder var trailing: Trailing

    var body: some View {
        HStack(spacing: Space.s) {
            VStack(alignment: .leading, spacing: Space.xxs) {
                Text(title).typeRole(.label).foregroundStyle(Ink.text.primary)
                Text(message).typeRole(.caption).foregroundStyle(isError ? Ink.text.error : Ink.text.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
            Spacer(minLength: Space.s)
            trailing
        }
        .padding(.vertical, Space.s).padding(.horizontal, Space.m)
        .background(Ink.surface.raised)
        .overlay(alignment: .leading) { Rectangle().fill(isError ? Ink.status.bad : Ink.selection).frame(width: Stroke.mark) }
        .overlay(Rectangle().strokeBorder(Ink.line.rule, lineWidth: Stroke.hairline))
        .accessibilityElement(children: .combine)
    }
}

extension Notice where Trailing == EmptyView {
    init(title: String, message: String, isError: Bool = false) {
        self.init(title: title, message: message, isError: isError) { EmptyView() }
    }
}
