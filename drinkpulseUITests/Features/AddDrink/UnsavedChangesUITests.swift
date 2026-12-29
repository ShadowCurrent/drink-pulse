import XCTest

/// Closing the Add Drink sheet with and without unsaved changes. The `-dp_uitest` store holds one
/// seeded 500 ml beer, which is the only Recent row.
///
/// XCTest, not Swift Testing: FB25692723 (see "UI tests" in AGENTS.md).
@MainActor
final class UnsavedChangesUITests: XCTestCase {
    private var app: XCUIApplication!
    private let drinkName = "Hazy IPA"

    override func setUpWithError() throws {
        continueAfterFailure = false
    }

    // MARK: - Close button

    func test_addDrink_closeWithChanges_asks() throws {
        openAddDrink()
        openType("Beer")
        app.typeCustomName(drinkName)
        goBack(from: "Beer")

        app.addDrinkCancelButton.tapWhenHittable()
        XCTAssertTrue(app.discardChangesButton.waitForExistence(timeout: 5), "Unsaved changes ask first")
        app.cancelDiscardByTappingOutside()
        XCTAssertTrue(listBar.exists, "A tap outside the dialog stays in the sheet")

        app.addDrinkCancelButton.tapWhenHittable()
        XCTAssertTrue(app.discardChangesButton.waitForExistence(timeout: 5))
        app.discardChangesButton.tap()
        XCTAssertTrue(listBar.waitForNonExistence(timeout: 5), "Discard Changes closes the sheet")
    }

    func test_addDrink_closeAfterPuttingTheNameBack_doesNotAsk() throws {
        openAddDrink()
        openType("Beer")
        app.typeCustomName(drinkName)
        app.clearCustomName(drinkName)
        goBack(from: "Beer")

        app.addDrinkCancelButton.tapWhenHittable()
        XCTAssertTrue(listBar.waitForNonExistence(timeout: 5), "Nothing to lose, so the sheet closes at once")
        XCTAssertFalse(app.discardChangesButton.exists)
    }

    /// The Recent row does not show the name typed for Beer, but closing would still lose it.
    func test_addDrink_closeAfterAnUntouchedRecentRow_stillAsks() throws {
        openAddDrink()
        openType("Beer")
        app.typeCustomName(drinkName)
        goBack(from: "Beer")

        app.buttons["addDrink.recentRow"].firstMatch.tapWhenHittable()
        XCTAssertTrue(app.navigationBars["Beer"].waitForExistence(timeout: 5))
        XCTAssertNotEqual(app.textFields["Custom Name"].value as? String, drinkName,
                          "A Recent row wins with its own name")
        goBack(from: "Beer")

        app.addDrinkCancelButton.tapWhenHittable()
        XCTAssertTrue(app.discardChangesButton.waitForExistence(timeout: 5),
                      "The draft still remembers the name")
    }

    /// A space is no new name for the Recent row, so the name typed for Beer has to stay.
    func test_addDrink_closeAfterASpaceOnARecentRow_stillAsks() throws {
        openAddDrink()
        openType("Beer")
        app.typeCustomName(drinkName)
        goBack(from: "Beer")

        openRecentRow()
        app.textFields["Custom Name"].tap()
        app.textFields["Custom Name"].typeText(" \n")
        goBack(from: "Beer")

        app.addDrinkCancelButton.tapWhenHittable()
        XCTAssertTrue(app.discardChangesButton.waitForExistence(timeout: 5), "The name typed for Beer is not lost")
    }

    func test_addDrink_renamedRecentRowPutBack_bringsBackTheTypedName() throws {
        openAddDrink()
        openType("Beer")
        app.typeCustomName(drinkName)
        goBack(from: "Beer")

        openRecentRow()
        app.typeCustomName("Stout")
        goBack(from: "Beer")
        openRecentRow()
        app.clearCustomName("Stout")
        goBack(from: "Beer")

        openType("Wine")
        XCTAssertEqual(app.textFields["Custom Name"].value as? String, drinkName)
    }

    /// The same for the volume and the strength; the seeded beer has 500 ml and 5 %.
    func test_addDrink_changedServingOfARecentRowPutBack_bringsBackThePickedServing() throws {
        openAddDrink()
        openType("Beer")
        pickServing("Can · 330 ml", "6.5%")
        goBack(from: "Beer")

        openRecentRow()
        pickServing("Big can · 440 ml", "5.5%")
        goBack(from: "Beer")
        openRecentRow()
        pickServing("Bottle · 500 ml", "5.0%")
        goBack(from: "Beer")

        app.addDrinkCancelButton.tapWhenHittable()
        XCTAssertTrue(app.discardChangesButton.waitForExistence(timeout: 5), "The serving picked for Beer is not lost")
        app.cancelDiscardByTappingOutside()

        openType("Beer")
        XCTAssertEqual(volumeWheel.value as? String, "Can · 330 ml")
        XCTAssertEqual(strengthWheel.value as? String, "6.5%")
    }

    // MARK: - Swipe down

    func test_addDrink_swipeDown_isBlockedOnlyWithChanges() throws {
        openAddDrink()
        openType("Beer")
        app.typeCustomName(drinkName)
        app.swipeSheetDown(on: "Beer")
        assertStays(on: "Beer")

        goBack(from: "Beer")
        app.swipeSheetDown(on: "Add Drink")
        assertStays(on: "Add Drink")

        openType("Beer")
        app.clearCustomName(drinkName)
        app.swipeSheetDown(on: "Beer")
        XCTAssertTrue(app.navigationBars["Beer"].waitForNonExistence(timeout: 5),
                      "Without changes the same swipe closes the sheet")
    }

    // MARK: - Draft

    func test_addDrink_nameStays_afterChoosingAnotherType() throws {
        openAddDrink()
        openType("Beer")
        app.typeCustomName(drinkName)
        goBack(from: "Beer")
        openType("Wine")
        XCTAssertEqual(app.textFields["Custom Name"].value as? String, drinkName)
    }

    // MARK: - Helpers

    private var listBar: XCUIElement { app.navigationBars["Add Drink"] }

    private func openAddDrink() {
        app = XCUIApplication.dpMake()
        app.launchArguments += ["-dp_onboarding_done", "YES", "-dp_uitest", "YES", "-dp_uitest_unit", "metric"]
        app.launch()
        app.buttons["Add Drink"].tapWhenHittable(timeout: 10)
        XCTAssertTrue(listBar.waitForExistence(timeout: 10))
    }

    private func openType(_ type: String) {
        app.buttons[type].tapWhenHittable()
        XCTAssertTrue(app.navigationBars[type].waitForExistence(timeout: 5))
        XCTAssertTrue(app.textFields["Custom Name"].waitForExistence(timeout: 5))
    }

    private var volumeWheel: XCUIElement { app.pickerWheels.element(boundBy: 0) }
    private var strengthWheel: XCUIElement { app.pickerWheels.element(boundBy: 1) }

    private func pickServing(_ volume: String, _ strength: String) {
        XCTAssertTrue(strengthWheel.waitForExistence(timeout: 5))
        volumeWheel.adjust(toPickerWheelValue: volume)
        strengthWheel.adjust(toPickerWheelValue: strength)
        XCTAssertEqual(volumeWheel.value as? String, volume)
        XCTAssertEqual(strengthWheel.value as? String, strength)
    }

    /// Opens the seeded beer, which has no name.
    private func openRecentRow() {
        app.buttons["addDrink.recentRow"].firstMatch.tapWhenHittable()
        XCTAssertTrue(app.navigationBars["Beer"].waitForExistence(timeout: 5))
        XCTAssertTrue(app.textFields["Custom Name"].waitForExistence(timeout: 5))
    }

    private func goBack(from type: String) {
        app.navigationBars[type].buttons["BackButton"].tapWhenHittable()
        XCTAssertTrue(app.navigationBars[type].waitForNonExistence(timeout: 5))
        XCTAssertTrue(listBar.waitForExistence(timeout: 5))
    }

    private func assertStays(on bar: String) {
        XCTAssertFalse(app.navigationBars[bar].waitForNonExistence(timeout: 2),
                       "With changes a swipe down does not close the sheet")
        XCTAssertFalse(app.discardChangesButton.exists, "A blocked swipe does not ask")
    }
}
