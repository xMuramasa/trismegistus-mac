import SwiftUI
import XCTest

@testable import TrismegistusUI

/// The window's sections (#41, #57; the review console since #95): order, shortcuts and where each keeps its selection.
final class SectionBarTests: XCTestCase {
    func testOrderShortcutsAndTooltips() {
        XCTAssertEqual(WindowSection.allCases, [.review, .github, .agents])
        XCTAssertEqual(WindowSection.allCases.map(\.key.character), ["1", "2", "3"])
        XCTAssertEqual(WindowSection.review.help, "Review (⌘1)")
        XCTAssertEqual(WindowSection.agents.help, "Agents (⌘3)")
    }

    func testEachSectionKeepsItsOwnSelection() {
        let keys = WindowSection.allCases.map(\.selectionKey)
        XCTAssertEqual(Set(keys).count, keys.count)
        XCTAssertEqual(WindowSection.review.selectionKey, "window.selection.review")
        XCTAssertEqual(WindowSection.agents.selectionKey, "window.selection.agents")
        XCTAssertFalse(keys.contains("window.section"))
    }

    /// `window.section` may still hold "chat", "news", "jobs" or "commands" (#92, #93, #95): with the raw value gone
    /// `@AppStorage` falls back to its default.
    func testStoredRemovedSectionsAreGone() {
        for gone in ["chat", "news", "jobs", "commands"] { XCTAssertNil(WindowSection(rawValue: gone)) }
    }

    func testKeptSelection() {
        XCTAssertEqual(WindowSection.kept("b", in: ["a", "b"]), "b")
        XCTAssertEqual(WindowSection.kept("gone", in: ["a", "b"]), "a")
        XCTAssertEqual(WindowSection.kept(nil, in: ["a"]), "a")
        XCTAssertNil(WindowSection.kept("a", in: []))
    }
}
