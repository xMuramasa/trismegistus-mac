import SwiftUI

/// A Review row's tag (#95): a conversation's or a run's state, or an issue's wait.
public enum ReviewMark: Sendable, Equatable {
    case state(StickerState)
    case wait(WaitState)

    var spoken: String {
        switch self {
        case .state(let state): state.spoken
        case .wait(let wait): wait.spoken
        }
    }
}

/// A Review row's avatar: a conversation's source, or the GitHub or agents glyph.
public enum ReviewAvatar: Sendable, Equatable {
    case source(SessionSource)
    case github, agents
}

/// One row of the window's Review list (#95, design 95b): the window's list card (`rowGround`, a card in the list
/// column) with the avatar, the title (semibold) and time, then the second line and the tag at the right.
public struct ReviewRow: View {
    let avatar: ReviewAvatar
    let title: String
    let time: String
    let line: String
    let mark: ReviewMark
    let isSelected: Bool

    public init(avatar: ReviewAvatar, title: String, time: String, line: String, mark: ReviewMark, isSelected: Bool = false) {
        self.avatar = avatar
        self.title = title
        self.time = time
        self.line = line
        self.mark = mark
        self.isSelected = isSelected
    }

    var spoken: String { [title, mark.spoken, time, line].filter { !$0.isEmpty }.joined(separator: ", ") }

    public var body: some View {
        HStack(spacing: Space.s) {
            avatarView
            VStack(alignment: .leading, spacing: 0) {
                HStack(spacing: Space.s) {
                    Text(title).typeRole(.quietTitle, weight: .semibold).foregroundStyle(Ink.text.primary).lineLimit(1)
                    Spacer(minLength: Space.s)
                    Text(time).typeRole(.caption).monospacedDigit().foregroundStyle(Ink.text.secondary).lineLimit(1).fixedSize()
                }
                .frame(height: Size.sticker.height)
                HStack(spacing: Space.s) {
                    Text(line).typeRole(.callout).monospacedDigit().foregroundStyle(Ink.text.secondary).lineLimit(1)
                    Spacer(minLength: 0)
                    switch mark {
                    case .state(let state): Sticker(state)
                    case .wait(let wait): Sticker(wait)
                    }
                }
                .frame(height: Space.xl)
            }
        }
        .padding(.horizontal, Space.m)
        .frame(height: Size.card)
        .rowGround(isSelected: isSelected)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(spoken)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }

    @ViewBuilder private var avatarView: some View {
        switch avatar {
        case .source(let source): SourceAvatar(source, size: Size.avatar.card)
        case .github: glyph(WindowSection.github.symbol)
        case .agents: glyph(WindowSection.agents.symbol)
        }
    }

    private func glyph(_ symbol: String) -> some View {
        Image(systemName: symbol).font(.system(size: Icon.avatar)).foregroundStyle(Ink.text.onPanel)
            .frame(width: Size.avatar.card, height: Size.avatar.card)
            .rounded(Radius.control, fill: Ink.avatar.app)
            .accessibilityHidden(true)
    }
}

/// Review's empty list and detail (#95, the empty-state pattern of 95a's detail): the section's mark in a raised square,
/// "Nothing waiting on you" and one line of explanation.
public struct ReviewEmpty: View {
    public init() {}

    public var body: some View {
        VStack(spacing: Space.s) {
            Image(systemName: WindowSection.review.symbol).font(.system(size: Icon.empty)).foregroundStyle(Ink.text.secondary)
                .padding(Space.s)
                .rounded(Radius.control, fill: Ink.surface.raised, edge: Ink.line.rule)
                .padding(.bottom, Space.xs)
            Text("Nothing waiting on you").typeRole(.headline).foregroundStyle(Ink.text.primary)
            Text("Approvals, live or failed runs, finished runs whose issue is still open, and issues at Needs check or labelled needs-design or needs-decision show up here.")
                .typeRole(.callout).foregroundStyle(Ink.text.secondary).multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)
        }
        .frame(maxWidth: Size.chatColumn / 2)
        .padding(Space.l)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}
