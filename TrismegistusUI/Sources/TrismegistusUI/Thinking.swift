import SwiftUI

// #74, design 16 (`design/opendesign/16-qol/`): an answer's thinking (16a).

/// `∴ THINKING · 4 STEPS ⌄` in an answer's chip row, before the commands chip, in its style (`.chip`); framed in ink
/// while its panel is open. `∴` (U+2234) is the system font's: Inter has none.
public struct ThinkingChip: View {
    let steps: Int
    @Binding var isOpen: Bool

    public init(steps: Int, isOpen: Binding<Bool>) {
        self.steps = steps
        self._isOpen = isOpen
    }

    public var body: some View {
        Button { isOpen.toggle() } label: {
            HStack(spacing: Space.s) {
                Text(verbatim: "∴").font(.system(size: Icon.m, weight: .semibold)).accessibilityHidden(true)
                Text(verbatim: "Thinking · \(steps) \(steps == 1 ? "step" : "steps")").typeRole(.controlLabel).monospacedDigit()
                    .lineLimit(1)
                Image(systemName: isOpen ? Symbol.chevronUp : Symbol.chevronDown).font(.system(size: Icon.xxs, weight: .bold))
                    .accessibilityHidden(true)
            }
            .foregroundStyle(Ink.text.primary)
            .padding(.horizontal, Space.s)
            .frame(height: Size.cardHeader)
            .fixedSize()
            .rounded(Radius.control, fill: isOpen ? Ink.surface.raised : Ink.surface.control, edge: isOpen ? Ink.line.strong : Ink.line.rule)
            .contentShape(RoundedRectangle(cornerRadius: Radius.control, style: .continuous))
        }
        .buttonStyle(.plain)
        .accessibilityValue(isOpen ? "Open" : "Folded")
    }
}

/// The unfolded thinking (`.thk`): one row per step, in order, split by `step` hairlines: its number, the thought (folded
/// to 3 lines with an underlined `more`), and what it led to (`→ terminal · ls`, `→ answer`).
public struct ThinkingPanel: View {
    public struct Step: Sendable, Equatable {
        public var thought: String
        /// nil: the step led to the answer.
        public var tool: String?
        public var detail: String

        public init(thought: String, tool: String? = nil, detail: String = "") {
            self.thought = thought
            self.tool = tool
            self.detail = detail
        }
    }

    let steps: [Step]
    /// ⌘F's marks over the thoughts (#76), the current one counted from the first step's.
    @Environment(\.findMarks) private var marks

    public init(steps: [Step]) { self.steps = steps }

    public var body: some View {
        let before = marks.map { m in steps.reduce(into: [0]) { $0.append($0[$0.count - 1] + m.count(AttributedString($1.thought))) } }
        VStack(alignment: .leading, spacing: 0) {
            ForEach(Array(steps.enumerated()), id: \.offset) { i, step in
                if i > 0 { Rectangle().fill(Ink.line.step).frame(height: Stroke.hairline) }
                row(i + 1, step, marks: before.flatMap { b in marks?.after(b[i]) })
            }
        }
        .padding(.vertical, Space.xs)
        .frame(maxWidth: .infinity, alignment: .leading)
        .rounded(Radius.control, fill: Ink.surface.thinking, edge: Ink.line.rule)
    }

    private func row(_ number: Int, _ step: Step, marks: FindMarks?) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: Space.s) {
            Text(verbatim: number < 10 ? "0\(number)" : "\(number)").typeRole(.stepNumber).monospacedDigit()
                .foregroundStyle(Ink.text.muted)
                .frame(width: Size.thinking.number, alignment: .leading)
            FoldingThought(text: step.thought, marks: marks).frame(maxWidth: .infinity, alignment: .leading)
            HStack(spacing: 0) {
                Text(verbatim: "→ ").typeRole(.caption)
                Text(verbatim: step.tool ?? "answer").typeRole(.stepTool).foregroundStyle(Ink.text.secondary)
                if step.tool != nil, !step.detail.isEmpty { Text(verbatim: " · " + step.detail).typeRole(.caption) }
            }
            .foregroundStyle(Ink.text.muted)
            .lineLimit(1)
            .fixedSize()
        }
        .padding(.horizontal, Space.m).padding(.vertical, Space.s)
        .accessibilityElement(children: .combine)
    }
}

/// A thought: 13 pt secondary at 1.45 line height, folded to `Size.thinking.lines` until its `more` is clicked.
struct FoldingThought: View {
    let text: String
    var marks: FindMarks? = nil
    @State private var isOpen = false
    @State private var shown: CGFloat = 0
    @State private var full: CGFloat = 0

    /// The text runs past its folded lines.
    var folds: Bool { full > shown + 1 }

    /// ⌘F's current match is in this thought: it unfolds so the match shows.
    private var holdsCurrent: Bool {
        guard let marks, let current = marks.current else { return false }
        return current >= 0 && current < marks.count(AttributedString(text))
    }

    var body: some View {
        VStack(alignment: .leading, spacing: Space.xxs) {
            thought
                .lineLimit(isOpen || holdsCurrent ? nil : Int(Size.thinking.lines))
                .onGeometryChange(for: CGFloat.self) { $0.size.height } action: { shown = $0 }
                .background(alignment: .topLeading) {
                    thought.fixedSize(horizontal: false, vertical: true).hidden()
                        .onGeometryChange(for: CGFloat.self) { $0.size.height } action: { full = $0 }
                }
            if !isOpen, !holdsCurrent, folds {
                Button { isOpen = true } label: {
                    Text(verbatim: "more").underline(true, color: Ink.line.rule).typeRole(.body).foregroundStyle(Ink.text.primary)
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Show the whole thought")
            }
        }
    }

    private var thought: some View {
        Text(marks?.marked(text) ?? AttributedString(text)).typeRole(.body).lineSpacing(Size.thinking.lineGap).foregroundStyle(Ink.text.secondary)
            .textSelection(.enabled)
    }
}

/// An answer's chip row with its thinking chip first, then `trailing` (the commands chip), and the panel under it while open.
public struct ThinkingBlock<Trailing: View>: View {
    let steps: [ThinkingPanel.Step]
    @Binding var isOpen: Bool
    let trailing: Trailing

    public init(steps: [ThinkingPanel.Step], isOpen: Binding<Bool>, @ViewBuilder trailing: () -> Trailing = { EmptyView() }) {
        self.steps = steps
        self._isOpen = isOpen
        self.trailing = trailing()
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: Space.s) {
            HStack(spacing: Space.s) {
                ThinkingChip(steps: steps.count, isOpen: $isOpen)
                trailing
            }
            if isOpen { ThinkingPanel(steps: steps) }
        }
    }
}
