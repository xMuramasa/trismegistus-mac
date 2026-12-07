import SwiftUI

/// What a row or a tab has to say, strongest first. The app shows approval and running; failed and done come with the
/// run alerts.
public enum StickerState: CaseIterable, Sendable {
    case approval, running, failed, done

    var word: String {
        switch self {
        case .approval: "Approval"
        case .running: "Run"
        case .failed: "Failed"
        case .done: "Done"
        }
    }

    /// What VoiceOver reads for it.
    var spoken: String {
        switch self {
        case .approval: "approval waiting"
        case .running: "running"
        case .failed: "failed, unseen"
        case .done: "done, unseen"
        }
    }

    /// The bar at the tag's left edge and the glyph.
    var mark: Color {
        switch self {
        case .approval: Ink.marker
        case .running: Ink.selection
        case .failed: Ink.status.error
        case .done: Ink.status.ok
        }
    }

    /// RUN is the one dark chip; the rest are light.
    var ground: Color { self == .running ? Ink.surface.darkPanel : Ink.surface.raised }
    var edge: Color { self == .running ? Ink.surface.darkPanel : Ink.line.rule }
    var text: Color { self == .running ? Ink.text.onPanel : Ink.text.primary }
}

/// The Review list's issues waiting on a look from Martin (#95, design 95b): the prototype's `wait` style, a blue bar
/// and an eye beside the word. Its own type so `StickerState`'s exhaustive users keep their four cases.
public enum WaitState: CaseIterable, Sendable {
    case check, design, decision

    var word: String {
        switch self {
        case .check: "Check"
        case .design: "Design"
        case .decision: "Decision"
        }
    }

    var spoken: String { "needs " + word.lowercased() }
}

/// The state's shape, so a tag never relies on colour: diamond, ring, cross, check, on a 12 pt grid.
struct StickerGlyph: Shape {
    let state: StickerState

    func path(in rect: CGRect) -> Path {
        var path = Path()
        var stroked = true
        switch state {
        case .approval:
            path = Path.svg("M6 1L11 6L6 11L1 6Z")
            stroked = false
        case .running:
            path.addArc(center: CGPoint(x: 6, y: 6), radius: Icon.sticker / 3, startAngle: .degrees(-90), endAngle: .degrees(180), clockwise: false)
        case .failed:
            path = Path.svg("M3 3L9 9M9 3L3 9")
        case .done:
            path = Path.svg("M2 6.5L5 9.5L10 2.5")
        }
        if stroked { path = path.strokedPath(StrokeStyle(lineWidth: Stroke.accent)) }
        return path.fitted(in: rect)
    }
}

/// The waits' eye on the same 12 pt grid: an almond outline and its pupil.
struct EyeGlyph: Shape {
    func path(in rect: CGRect) -> Path {
        var path = Path.svg("M1 6L3.5 3.5L6 2.5L8.5 3.5L11 6L8.5 8.5L6 9.5L3.5 8.5Z")
            .strokedPath(StrokeStyle(lineWidth: Stroke.accent, lineJoin: .round))
        path.addEllipse(in: CGRect(x: 4.5, y: 4.5, width: 3, height: 3))
        return path.fitted(in: rect)
    }
}

private extension Path {
    /// From the 12 pt glyph grid into `rect`.
    func fitted(in rect: CGRect) -> Path {
        applying(CGAffineTransform(translationX: rect.minX, y: rect.minY).scaledBy(x: rect.width / Icon.sticker, y: rect.height / Icon.sticker))
    }
}

/// A state tag (#69, design 13 #a3, replacing B2's sticker): 18 pt, a light chip with a rule hairline and `tag` corners,
/// a 2 pt bar in the state's colour at its left edge, the small coloured glyph, then the word in tracked caps. RUN is the
/// dark-panel chip with a yellow bar, ring and time. `showsWord` off keeps the glyph and the time; a badge is the glyph
/// alone (the panel's rows), 16 pt. A wait (#95) is a light chip with a blue bar and eye.
public struct Sticker: View {
    private let word: String
    private let spoken: String
    private let mark: Color
    private let ground: Color
    private let edge: Color
    private let ink: Color
    private let glyph: AnyShape
    let time: String?
    let showsWord: Bool
    let isBadge: Bool

    public init(_ state: StickerState, time: String? = nil, showsWord: Bool = true, isBadge: Bool = false) {
        word = state.word
        spoken = state.spoken
        mark = state.mark
        ground = state.ground
        edge = state.edge
        ink = state.text
        glyph = AnyShape(StickerGlyph(state: state))
        self.time = time
        self.showsWord = showsWord
        self.isBadge = isBadge
    }

    public init(_ wait: WaitState) {
        word = wait.word
        spoken = wait.spoken
        mark = Ink.text.link
        ground = Ink.surface.raised
        edge = Ink.line.rule
        ink = Ink.text.primary
        glyph = AnyShape(EyeGlyph())
        time = nil
        showsWord = true
        isBadge = false
    }

    public var body: some View {
        let shape = RoundedRectangle(cornerRadius: Radius.tag, style: .continuous)
        HStack(spacing: 0) {
            glyph.fill(mark)
                .frame(width: Size.sticker.glyph, height: Size.sticker.glyph)
                .frame(width: isBadge ? Size.sticker.badgeCell : Size.sticker.cell)
            if !isBadge, showsWord || time != nil {
                HStack(spacing: Space.xs) {
                    if showsWord { Text(word).typeRole(.tag).foregroundStyle(ink) }
                    if let time { Text(verbatim: time).typeRole(.tag).monospacedDigit().foregroundStyle(mark) }
                }
                .lineLimit(1).fixedSize()
                .padding(.trailing, Space.s)
            }
        }
        .padding(.leading, Stroke.accent)
        .frame(height: isBadge ? Size.sticker.badge : Size.sticker.height)
        .background(ground)
        .overlay(alignment: .leading) { Rectangle().fill(mark).frame(width: Stroke.accent) }
        .clipShape(shape)
        .overlay(shape.strokeBorder(edge, lineWidth: Stroke.hairline))
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(spoken)
    }
}
