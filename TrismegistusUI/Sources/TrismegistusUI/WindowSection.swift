import SwiftUI

/// The main window's sections (#41; the review console since #95), in the section panel's order, top to bottom: ⌘1…⌘3.
public enum WindowSection: String, CaseIterable, Identifiable, Sendable {
    case review, github, agents

    public var id: Self { self }

    public var title: String {
        switch self {
        case .review: "Review"
        case .github: "GitHub"
        case .agents: "Agents"
        }
    }

    public var symbol: String {
        switch self {
        case .review: "checkmark.square"
        case .github: "checklist"
        case .agents: "cpu"
        }
    }

    private var number: Int { Self.allCases.firstIndex(of: self)! + 1 }

    /// With ⌘: 1 for the first section.
    public var key: KeyEquivalent { KeyEquivalent(Character(String(number))) }

    /// The panel row's shortcut: `⌘1`.
    public var shortcut: String { "⌘\(number)" }

    /// The tooltip: `Review (⌘1)`.
    public var help: String { "\(title) (\(shortcut))" }

    /// The `UserDefaults` key of the section's own selection.
    public var selectionKey: String { "window.selection.\(rawValue)" }

    /// The selection a list keeps when its items change: the same one while it is listed, else the first.
    public static func kept(_ selection: String?, in ids: [String]) -> String? {
        if let selection, ids.contains(selection) { return selection }
        return ids.first
    }
}
