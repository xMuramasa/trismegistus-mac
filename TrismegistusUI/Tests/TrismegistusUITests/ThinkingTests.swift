import AppKit
import SwiftUI
import XCTest

@testable import TrismegistusUI

/// #74, design 16: the thinking chip and panel (16a, the 16-states rows) and the WORKING line's thought. Writes `TrismegistusUI/.build/snapshots/Thinking-*.png`.
@MainActor
final class ThinkingTests: XCTestCase {
    static let steps = [
        ThinkingPanel.Step(
            thought: "I want to check what the window exposes before clicking anything, so I'll read the accessibility tree first "
                + "rather than take a screenshot. The tree should list the sidebar sections as buttons with their titles, and if "
                + "it doesn't I'll fall back to pressing each section in turn and reading the list title back, which takes longer.",
            tool: "terminal", detail: "cua-driver inspect"),
        ThinkingPanel.Step(thought: "Everything I was asked to check works. I should tell him the daemon is still running so he can stop it."),
    ]

    /// In a real window: menus, text selection and geometry callbacks run only there.
    private func shot<V: View>(_ name: String, width: CGFloat, height: CGFloat, @ViewBuilder _ content: () -> V) throws -> NSBitmapImageRep {
        let root = content().frame(width: width, height: height, alignment: .topLeading).background(Ink.surface.window)
            .environment(\.colorScheme, .light)
        let window = NSWindow(contentRect: NSRect(x: 0, y: 0, width: width, height: height), styleMask: [.borderless], backing: .buffered, defer: false)
        window.appearance = NSAppearance(named: .aqua)
        window.colorSpace = .sRGB
        window.contentView = NSHostingView(rootView: root)
        window.orderFrontRegardless()
        defer { window.orderOut(nil) }
        RunLoop.main.run(until: Date().addingTimeInterval(0.8))
        let view = try XCTUnwrap(window.contentView)
        let rep = try XCTUnwrap(view.bitmapImageRepForCachingDisplay(in: view.bounds))
        view.cacheDisplay(in: view.bounds, to: rep)
        let png = try XCTUnwrap(rep.representation(using: .png, properties: [:]))
        try FileManager.default.createDirectory(at: SnapshotTests.directory, withIntermediateDirectories: true)
        try png.write(to: SnapshotTests.directory.appendingPathComponent("Thinking-\(name).png"))
        return rep
    }

    private func fitting(_ view: some View, width: CGFloat? = nil) -> CGSize {
        let host = NSHostingView(rootView: view.frame(width: width).fixedSize(horizontal: width == nil, vertical: true))
        return host.fittingSize
    }

    private func light(_ rep: NSBitmapImageRep, _ x: CGFloat, _ y: CGFloat) -> CGFloat {
        let scale = CGFloat(rep.pixelsWide) / rep.size.width
        return rep.colorAt(x: Int(x * scale), y: Int(y * scale))?.redComponent ?? -1
    }

    // MARK: 16-states

    func testTheStatesRows() throws {
        let width: CGFloat = 640
        let commands = CommandChip(commands: 4, duration: "6.1 s", isOpen: .constant(false))
        _ = try shot("States", width: width, height: 520) {
            VStack(alignment: .leading, spacing: Space.xl) {
                ThinkingBlock(steps: Self.steps, isOpen: .constant(false)) { commands }
                ThinkingBlock(steps: Self.steps, isOpen: .constant(true)) { commands }
                WorkLine(detail: "00:38 · 2 tools · thinking: “The Settings tabs are buttons too; I'll press each and read the title back before I report.”") {
                    EmptyView()
                }
                .lineLimit(1)
                commands
            }
            .padding(Space.l)
            .environment(\.hairlineControls, true)
        }
        // The chip is the commands chip's height; unfolding adds the panel under the row.
        XCTAssertEqual(fitting(ThinkingChip(steps: 4, isOpen: .constant(false))).height, Size.cardHeader)
        let folded = fitting(ThinkingBlock(steps: Self.steps, isOpen: .constant(false)), width: width).height
        let open = fitting(ThinkingBlock(steps: Self.steps, isOpen: .constant(true)), width: width).height
        XCTAssertEqual(folded, Size.cardHeader)
        XCTAssertGreaterThan(open, folded + 3 * 13)
    }

    func testTheOpenChipIsFramedInInk() throws {
        let rep = try shot("Chip", width: 240, height: 40) {
            HStack(spacing: Space.s) {
                ThinkingChip(steps: 4, isOpen: .constant(true))
                ThinkingChip(steps: 4, isOpen: .constant(false))
            }
            .padding(Space.s)
        }
        let open = fitting(ThinkingChip(steps: 4, isOpen: .constant(true))).width
        XCTAssertLessThan(light(rep, Space.s + 0.25, Space.s + Size.cardHeader / 2), 0.3, "the open chip's ink edge")
        XCTAssertGreaterThan(light(rep, Space.s + open + Space.s + 0.25, Space.s + Size.cardHeader / 2), 0.7, "the folded chip's rule edge")
    }

    /// A long thought folds to 3 lines with `more`; a short one shows whole, with no `more`.
    func testALongThoughtFoldsToThreeLines() throws {
        let long = Self.steps[0].thought
        let short = Self.steps[1].thought
        func height(_ text: String, lines: Int?) -> CGFloat {
            fitting(Text(verbatim: text).typeRole(.body).lineSpacing(Size.thinking.lineGap).lineLimit(lines), width: 300).height
        }
        let frames = Frames()
        _ = try shot("Fold", width: 360, height: 220) {
            VStack(alignment: .leading, spacing: Space.l) {
                FoldingThought(text: long).frame(width: 300)
                    .onGeometryChange(for: CGRect.self) { $0.frame(in: .global) } action: { frames.title = $0 }
                FoldingThought(text: short).frame(width: 300)
                    .onGeometryChange(for: CGRect.self) { $0.frame(in: .global) } action: { frames.avatar = $0 }
            }
            .padding(Space.l)
        }
        // Fitting sizes don't run the fold's measurements; the window does.
        let folded = frames.title.height
        XCTAssertGreaterThan(height(long, lines: nil), height(long, lines: 3), "the long thought runs past 3 lines at 300 pt")
        XCTAssertGreaterThan(folded, height(long, lines: 3) + Space.s, "3 lines and the `more` under them")
        XCTAssertLessThan(folded, height(long, lines: nil))
        XCTAssertEqual(frames.avatar.height, height(short, lines: nil), accuracy: 0.5, "no `more`")
    }

    /// The WORKING line stays one line with a thought that wouldn't fit.
    func testTheWorkingLineKeepsToOneLine() {
        func height(_ detail: String) -> CGFloat {
            fitting(WorkLine(detail: detail) { EmptyView() }.lineLimit(1).environment(\.hairlineControls, true), width: 452).height
        }
        let thought = "00:38 · 2 tools · thinking: “" + String(repeating: "The Settings tabs are buttons too. ", count: 6) + "”"
        XCTAssertEqual(height(thought), height("00:38 · 2 tools"))
    }

    final class Frames {
        var avatar = CGRect.zero
        var title = CGRect.zero
    }
}
