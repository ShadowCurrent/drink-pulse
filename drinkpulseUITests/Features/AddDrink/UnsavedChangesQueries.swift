import XCTest

/// What the unsaved-changes tests of Add Drink and Edit Drink share.
@MainActor
extension XCUIApplication {
    /// The only action of the question. The anchored dialog has no Cancel button: a tap outside it
    /// cancels.
    var discardChangesButton: XCUIElement { buttons["Discard Changes"].firstMatch }

    private var customNameField: XCUIElement { textFields["Custom Name"] }

    func typeCustomName(_ name: String) {
        XCTAssertTrue(customNameField.waitForExistence(timeout: 5))
        customNameField.tap()
        customNameField.typeText(name + "\n")
        XCTAssertEqual(customNameField.value as? String, name)
    }

    /// Deletes the name from its end, character by character, as a user does.
    func clearCustomName(_ name: String) {
        customNameField.coordinate(withNormalizedOffset: CGVector(dx: 0.97, dy: 0.5)).tap()
        customNameField.typeText(
            String(repeating: XCUIKeyboardKey.delete.rawValue, count: name.count) + "\n")
        XCTAssertNotEqual(customNameField.value as? String, name)
    }

    func cancelDiscardByTappingOutside() {
        coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.62)).tap()
        XCTAssertTrue(discardChangesButton.waitForNonExistence(timeout: 5), "A tap outside cancels")
    }
}

@MainActor
extension XCUIElement {
    /// Waits until a transition has finished and the element takes taps, then taps it.
    func tapWhenHittable(timeout: TimeInterval = 5, file: StaticString = #filePath, line: UInt = #line) {
        let expectation = XCTNSPredicateExpectation(
            predicate: NSPredicate(format: "exists == true AND hittable == true"), object: self)
        XCTAssertEqual(XCTWaiter().wait(for: [expectation], timeout: timeout), .completed,
                       "\(self) should take taps", file: file, line: line)
        tap()
    }
}
