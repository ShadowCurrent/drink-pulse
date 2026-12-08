import XCTest

/// Add Drink step 2: a focused name, notes or price field shows the Hide Keyboard button above
/// the keyboard, and tapping it hides the keyboard (and the button with it).
@MainActor
final class KeyboardDismissUITests: XCTestCase {
    private var app: XCUIApplication!

    override func setUpWithError() throws {
        continueAfterFailure = false
    }

    private func launchApp() {
        app = XCUIApplication.dpMake()
        app.launchArguments += [
            "-dp_onboarding_done", "YES",
            "-dp_uitest", "YES",
            "-dp_uitest_unit", "metric",
        ]
        app.launch()
    }

    func test_nameField_hideButtonHidesKeyboard() throws {
        launchApp()
        openBeerDetail()

        let name = app.textFields["Custom Name"]
        XCTAssertTrue(name.waitForExistence(timeout: 5), "Custom Name field should be present")
        assertHideButtonHidesKeyboard(tapping: name, typing: "Hide test", fieldName: "Custom Name")
        XCTAssertEqual(name.value as? String, "Hide test",
                       "Hiding the keyboard must not clear the typed Custom Name text")
    }

    func test_notesField_hideButtonHidesKeyboard() throws {
        launchApp()
        openBeerDetail()

        // The notes field is a vertical-axis text field: a text view, or a text field by placeholder.
        let notes = { [app] () -> XCUIElement in
            let textView = app!.textViews.firstMatch
            return textView.exists ? textView : app!.textFields["e.g. Friday pub night with Anna"]
        }
        scrollIntoView(notes)
        assertHideButtonHidesKeyboard(tapping: notes(), typing: "Hide test", fieldName: "Notes")
    }

    func test_priceField_hideButtonHidesKeyboard() throws {
        launchApp()
        openBeerDetail()

        let price = { [app] () -> XCUIElement in app!.textFields["Price (optional)"] }
        scrollIntoView(price)
        assertHideButtonHidesKeyboard(tapping: price(), typing: "12", fieldName: "Price")
    }

    // MARK: - Helpers

    private var hideButton: XCUIElement { app.buttons["keyboard.hide"] }

    /// Focuses `field`, types a fixed string, then checks the keyboard and the Hide Keyboard
    /// button appear and both go away after tapping the button.
    private func assertHideButtonHidesKeyboard(tapping field: XCUIElement, typing text: String,
                                                fieldName: String) {
        field.tap()
        XCTAssertTrue(app.keyboards.firstMatch.waitForExistence(timeout: 5),
                      "\(fieldName): the software keyboard should appear after tapping the field")
        field.typeText(text)
        XCTAssertTrue(hideButton.waitForExistence(timeout: 5),
                      "\(fieldName): the Hide Keyboard button should be shown above the keyboard")
        hideButton.tap()
        XCTAssertTrue(app.keyboards.firstMatch.waitForNonExistence(timeout: 5),
                      "\(fieldName): the keyboard should hide after tapping Hide Keyboard")
        XCTAssertTrue(hideButton.waitForNonExistence(timeout: 5),
                      "\(fieldName): the Hide Keyboard button should leave with the keyboard")
    }

    /// Rows below the fold are lazy: they do not exist until laid out, so `element` is re-evaluated
    /// on every pass. The drag starts low on the screen, because a swipe from the centre turns the
    /// serving wheels. Call this while the keyboard is hidden: an interactive scroll would close it.
    private func scrollIntoView(_ element: () -> XCUIElement) {
        for _ in 0..<6 where !isOnScreen(element()) {
            let start = app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.85))
            start.press(forDuration: 0.05, thenDragTo: app.coordinate(
                withNormalizedOffset: CGVector(dx: 0.5, dy: 0.25)))
            usleep(800_000) // let the scroll settle before reading frames
        }
        XCTAssertTrue(element().waitForExistence(timeout: 5), "The field should be in the form")
    }

    /// `isHittable` throws for a lazy row that is not laid out yet, so check the frame.
    private func isOnScreen(_ element: XCUIElement) -> Bool {
        guard element.exists else { return false }
        let window = app.windows.firstMatch.frame
        return element.frame.minY > window.minY + 120 && element.frame.maxY < window.maxY - 100
    }

    private func openBeerDetail() {
        let home = app.tabBars.buttons[UITestTabs.today]
        XCTAssertTrue(home.waitForExistence(timeout: 10), "Home tab should be accessible")
        home.tap()
        let addButton = app.buttons["Add Drink"]
        XCTAssertTrue(addButton.waitForExistence(timeout: 5), "Add Drink button should be visible")
        addButton.tap()
        let beerTile = app.buttons["Beer"]
        XCTAssertTrue(beerTile.waitForExistence(timeout: 10), "Beer row should be visible")
        beerTile.tap()
        XCTAssertTrue(app.navigationBars["Beer"].waitForExistence(timeout: 5),
                      "Beer detail screen should appear")
    }
}
