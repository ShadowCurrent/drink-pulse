import XCTest

/// Tab and navigation titles UI tests look up (plan 0046, D0046-1): one constant, so a rename
/// is one edit.
enum UITestTabs {
    static let today = "Today"
}

extension XCUIApplication {
    /// A tab's button in either layout: the horizontal tab bar, or the vertical bar of iPhone Duo,
    /// which exposes no `tabBars` element. The Back button can carry the same label.
    @MainActor
    func dpTab(_ title: String) -> XCUIElement {
        let inTabBar = tabBars.buttons[title]
        guard !inTabBar.exists else { return inTabBar }
        return buttons.matching(
            NSPredicate(format: "label == %@ AND identifier != 'BackButton'", title)
        ).firstMatch
    }

    /// Checks the "Today" toolbar button: text in a horizontal bar; in the vertical bar an icon in
    /// the same column as Add Drink instead of text over the large title.
    @MainActor
    func dpAssertTodayFitsBar(_ button: XCUIElement, file: StaticString = #filePath, line: UInt = #line) {
        let frame = button.frame
        guard !tabBars.firstMatch.exists else {
            XCTAssertGreaterThan(frame.width, frame.height * 1.4, "The horizontal bar shows the word Today",
                                 file: file, line: line)
            return
        }
        XCTAssertLessThan(frame.width, frame.height * 1.4, "The vertical bar shows an icon",
                          file: file, line: line)
        XCTAssertEqual(frame.midX, buttons["addDrink.button"].frame.midX, accuracy: 10,
                       "The button sits in the vertical bar, clear of the title", file: file, line: line)
    }

    /// Drags the page by a short distance; positive `points` scroll down.
    @MainActor
    func dpScroll(by points: CGFloat) {
        let start = coordinate(withNormalizedOffset: CGVector(dx: 0.4, dy: 0.6))
        start.press(forDuration: 0.05, thenDragTo: start.withOffset(CGVector(dx: 0, dy: -points)))
    }
}
