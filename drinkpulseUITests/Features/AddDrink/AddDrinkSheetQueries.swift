import XCTest

/// Locale-free queries for the system-provided controls of the Add Drink sheet (UIT-03, D-14).
///
/// The sheet's cancel button (`Button(role: .cancel)` with no app title) and the sheet grabber
/// carry system-provided labels, so they are matched by position, never by label. Positions come
/// from the 13-10 hierarchy probe: the cancel button is the only (index 0) button of the
/// "Add Drink" bar, and the grabber has no identifier and sits centred above the sheet's bar.
@MainActor
extension XCUIApplication {
    /// The Add Drink sheet's cancel button: the leading button of the app-titled bar.
    var addDrinkCancelButton: XCUIElement {
        navigationBars["Add Drink"].buttons.element(boundBy: 0)
    }

    /// Types into the search field of step 1.
    func searchDrinks(for text: String) {
        let field = searchFields.firstMatch
        XCTAssertTrue(field.waitForExistence(timeout: 5), "Step 1 should offer a search field")
        field.tap()
        field.typeText(text)
    }

    /// Deletes the phrase character by character: the field's clear button has a system label.
    func clearDrinkSearch(_ text: String) {
        searchDrinks(for: String(repeating: XCUIKeyboardKey.delete.rawValue, count: text.count))
        XCTAssertNotEqual(searchFields.firstMatch.value as? String, text)
    }

    /// Waits up to `timeout` for the sheet grabber: a button horizontally centred in the window
    /// (within 2 pt) whose centre lies above `bar`'s top edge (probe: grabber 151,58 100x24;
    /// bar top 78). A bounded condition wait: `XCTWaiter` re-evaluates the predicate until it
    /// holds or `timeout` expires, with no fixed pause.
    func waitForSheetGrabber(above bar: XCUIElement, timeout: TimeInterval = 5) -> Bool {
        let found = NSPredicate { _, _ in self.sheetGrabberExists(above: bar) }
        let expectation = XCTNSPredicateExpectation(predicate: found, object: nil)
        return XCTWaiter().wait(for: [expectation], timeout: timeout) == .completed
    }

    private func sheetGrabberExists(above bar: XCUIElement) -> Bool {
        guard bar.exists else { return false }
        let windowMidX = windows.firstMatch.frame.midX
        let barTop = bar.frame.minY
        return buttons.allElementsBoundByIndex.contains { button in
            let frame = button.frame
            return abs(frame.midX - windowMidX) <= 2 && frame.midY < barTop
        }
    }
}
