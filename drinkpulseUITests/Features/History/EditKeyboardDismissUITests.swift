import XCTest

/// Edit Drink: the Custom Name field shows the Hide Keyboard button above the keyboard, and
/// tapping it hides the keyboard without losing text or leaving the screen. The `-dp_uitest`
/// store holds one seeded 500 ml beer.
@MainActor
final class EditKeyboardDismissUITests: XCTestCase {
    private var app: XCUIApplication!

    override func setUpWithError() throws {
        continueAfterFailure = false
    }

    private func launch() {
        app = XCUIApplication.dpMake()
        app.launchArguments += [
            "-dp_onboarding_done", "YES",
            "-dp_uitest", "YES",
            "-dp_uitest_unit", "metric",
        ]
        app.launch()
    }

    func test_editDrinkNameField_hideButtonHidesKeyboard() throws {
        launch()
        openEdit()

        let name = app.textFields["Custom Name"]
        XCTAssertTrue(name.waitForExistence(timeout: 5), "Custom Name field should be present")
        name.tap()
        XCTAssertTrue(app.keyboards.firstMatch.waitForExistence(timeout: 5),
                      "Edit name: the software keyboard should appear after tapping the field")
        name.typeText("Hide test")
        XCTAssertTrue(hideButton.waitForExistence(timeout: 5),
                      "Edit name: the Hide Keyboard button should be shown above the keyboard")
        hideButton.tap()
        XCTAssertTrue(app.keyboards.firstMatch.waitForNonExistence(timeout: 5),
                      "Edit name: the keyboard should hide after tapping Hide Keyboard")
        XCTAssertTrue(hideButton.waitForNonExistence(timeout: 5),
                      "Edit name: the Hide Keyboard button should leave with the keyboard")
        XCTAssertEqual(name.value as? String, "Hide test",
                       "Hiding the keyboard must not clear the typed Custom Name text")
        XCTAssertTrue(editBar.exists, "Hiding the keyboard must not pop Edit Drink")
    }

    // MARK: - Helpers

    private var hideButton: XCUIElement { app.buttons["keyboard.hide"] }
    private var editBar: XCUIElement { app.navigationBars["Edit Drink"] }

    private func openEdit() {
        let tab = app.tabBars.buttons["History"]
        XCTAssertTrue(tab.waitForExistence(timeout: 10))
        tab.tap()
        let beer = row(containing: "500 ml")
        XCTAssertTrue(beer.waitForExistence(timeout: 10), "Seeded beer row should be listed")
        beer.tap()
        XCTAssertTrue(editBar.waitForExistence(timeout: 5), "Tapping a row opens Edit Drink")
    }

    private func row(containing substring: String) -> XCUIElement {
        app.buttons.matching(NSPredicate(format: "label CONTAINS %@", substring)).firstMatch
    }
}
