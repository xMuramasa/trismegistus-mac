import SwiftUI
import XCTest

@testable import TrismegistusUI

/// Search (#76, design 18 in `design/opendesign/18-search/`): the find bar and the marks in the transcript (18c). The
/// hit cards (18a) and their states went with the window's Chat section (#95). Writes `A3-Search*.png` beside the other
/// a3 snapshots.
extension WindowA3Tests {
    /// A find bar in a host that owns its focus.
    private struct Bar: View {
        @State var query: String
        let status: FindBar.Status
        @FocusState private var focused: Bool

        var body: some View {
            var bar = FindBar(query: $query, status: status, focus: $focused, onPrevious: {}, onNext: {}, onClose: {})
            bar.forceFocused = true
            return bar
        }
    }

    func testFindBar() throws {
        XCTAssertEqual(fitting(Bar(query: "", status: .empty).frame(width: 720)).height, Size.find.bar)
        let rows: [(String, FindBar.Status)] = [("", .empty), ("emulator", .matches(current: 1, total: 4)), ("zebra", .none),
                                                ("android", .loading), ("android", .matches(current: 3, total: 9))]
        let shot = try shot("SearchFindBar", width: 720, height: CGFloat(rows.count) * (Size.find.bar + Space.s)) {
            VStack(spacing: Space.s) {
                ForEach(rows.indices, id: \.self) { i in Bar(query: rows[i].0, status: rows[i].1) }
            }
        }
        func top(_ i: Int) -> CGFloat { CGFloat(i) * (Size.find.bar + Space.s) }
        // White at 88 % with a rule hairline under it; the field's ink edge; the count left of the arrows.
        XCTAssertTrue(shot.isColor(600, top(0) + Size.find.bar - 0.5, Ink.line.rule, tolerance: 0.05), "the rule under the bar")
        let fieldTop = top(1) + (Size.find.bar - Size.control) / 2
        XCTAssertLessThan(shot.light(Space.l + 100, fieldTop + 0.5), 0.3, "the field's ink edge while focused")
        let count = CGRect(x: Space.l + Size.find.field + Space.s, y: top(2) + 12, width: Size.find.count, height: 20)
        XCTAssertTrue(shot.contains(Ink.status.error, in: count, tolerance: 0.12), "No matches in terminal red")
        XCTAssertFalse(shot.contains(Ink.status.error, in: count.offsetBy(dx: 0, dy: top(1) - top(2)), tolerance: 0.12), "1 of 4 is grey")
        XCTAssertEqual(FindBar.count(.matches(current: 3, total: 9)), "3 of 9")
        XCTAssertEqual(FindBar.count(.loading), "Loading earlier messages…")
        XCTAssertEqual(FindBar.count(.empty), "")
    }

    /// 18c's transcript: every match light yellow, the current one solid with an ink underline, its message with the
    /// 3 pt yellow edge; a user message with marks keeps its box.
    func testMarksInTheTranscript() throws {
        let answer: [MarkdownPart<Int>] = [
            .prose(MarkdownText.styled("A hidden phone the size of your S21 FE, using the Android 37 image Android Studio had already installed.", role: .message)),
            .code(language: "bash", text: "$ emulator -avd android_37"),
        ]
        let words = FindMarks(query: "android")
        XCTAssertEqual(words.count(in: answer), 3, "two in the prose, one in the code")
        let shot = try shot("Search18c", width: 600, height: 260) {
            VStack(alignment: .leading, spacing: Space.xl) {
                MarkdownView(answer, role: .message) { _ in EmptyView() }
                    .padding(.horizontal, Space.m)
                    .findEdge(FindMarks(query: "android", current: 1))
                    .environment(\.findMarks, FindMarks(query: "android", current: 1))
                FindableUserText("does it run the android 36 image too?")
                    .environment(\.findMarks, FindMarks(query: "android"))
            }
            .environment(\.hairlineControls, true)
            .padding(Space.l)
        }
        let all = CGRect(x: 0, y: 0, width: 600, height: 260)
        XCTAssertTrue(contains(shot, in: all) { $0[0] > 0.95 && $0[1] > 0.9 && $0[2] < 0.1 }, "the current match, solid yellow")
        XCTAssertTrue(contains(shot, in: all) { $0[0] > 0.95 && $0[1] > 0.9 && (0.3...0.55).contains($0[2]) }, "the others light yellow")
        XCTAssertTrue(shot.isColor(Space.l + 1, Space.l + 8, Ink.find.current, tolerance: 0.05), "the message's yellow edge \(shot.rgb(Space.l + 1, Space.l + 8))")
        let user = CGRect(x: Space.l, y: 170, width: 560, height: 70)
        XCTAssertTrue(contains(shot, in: user) { $0[0] > 0.95 && (0.3...0.55).contains($0[2]) }, "your message's match")
        XCTAssertFalse(shot.isColor(Space.l + 1, 200, Ink.find.current, tolerance: 0.05), "no edge without the current match")
    }

    func testFindMatchingRules() {
        XCTAssertEqual(FindMarks.words(#"Android "image too" emul* AND NOT x"#), ["Android", "image too", "emul", "x"])
        let marks = FindMarks(query: "android image")
        XCTAssertEqual(marks.count(in: ["Android 37 image, android 36"]), 3, "case-insensitive, every occurrence")
        XCTAssertEqual(marks.count(in: ["Android only"]), 0, "every word must be there")
        XCTAssertEqual(marks.count(in: ["android", "an image"]), 2, "across the row's texts")
        XCTAssertEqual(FindMarks(query: "an and").count(in: ["android"]), 1, "overlapping words mark once")
        XCTAssertTrue(FindMarks(query: "  ").isEmpty)
        // The current match is counted from the row's first: a part after 2 matches has it at 0.
        XCTAssertEqual(FindMarks(query: "a", current: 2).after(2).current, 0)
        let marked = FindMarks(query: "an", current: 1).marked("an an an")
        let currentRuns = marked.runs.filter { $0.attributes.swiftUI.underlineStyle != nil }
        XCTAssertEqual(currentRuns.count, 1, "one current match")
        XCTAssertEqual(String(marked.characters[currentRuns[0].range]), "an")
        XCTAssertEqual(marked.characters.distance(from: marked.startIndex, to: currentRuns[0].range.lowerBound), 3, "the second one")
        let snippet = FindMarks.snippet("…the Android app", marks: [NSRange(location: 5, length: 7)])
        XCTAssertEqual(snippet.runs.filter { $0.attributes.swiftUI.backgroundColor != nil }.map { String(snippet.characters[$0.range]) }, ["Android"],
                       "the relay's UTF-16 marks, past the ellipsis")
    }

    /// Some pixel in the box passes `test` (its sRGB components).
    private func contains(_ shot: Shot, in box: CGRect, _ test: ([CGFloat]) -> Bool) -> Bool {
        stride(from: box.minX, to: box.maxX, by: 0.5).contains { x in stride(from: box.minY, to: box.maxY, by: 0.5).contains { y in test(shot.rgb(x, y)) } }
    }
}
