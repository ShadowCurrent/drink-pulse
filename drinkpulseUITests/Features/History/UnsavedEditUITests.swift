import XCTest

/// Leaving Edit Drink with and without unsaved changes. The `-dp_uitest` store holds one seeded
/// 500 ml beer.
///
/// XCTest, not Swift Testing: FB25692723 (see "UI tests" in AGENTS.md).
@MainActor
final class UnsavedEditUITests: XCTestCase {
    private var app: XCUIApplication!
    private let drinkName = "Hazy IPA"

    override func setUpWithError() throws {
        continueAfterFailure = false
    }

    func test_editDrink_backWithChanges_asks() throws {
        openEdit()
        app.typeCustomName(drinkName)

        guardedBack.tapWhenHittable()
        XCTAssertTrue(app.discardChangesButton.waitForExistence(timeout: 5), "Unsaved changes ask first")
        app.cancelDiscardByTappingOutside()
        XCTAssertEqual(app.textFields["Custom Name"].value as? String, drinkName, "Cancelling keeps the edit")

        guardedBack.tapWhenHittable()
        XCTAssertTrue(app.discardChangesButton.waitForExistence(timeout: 5))
        app.discardChangesButton.tap()
        XCTAssertTrue(editBar.waitForNonExistence(timeout: 5), "Discard Changes goes back to History")
    }

    func test_editDrink_afterPuttingTheNameBack_systemBackLeavesWithoutAsking() throws {
        openEdit()
        app.typeCustomName(drinkName)
        XCTAssertTrue(guardedBack.waitForExistence(timeout: 5))
        XCTAssertFalse(systemBack.exists, "With changes the system Back button is replaced")
        app.clearCustomName(drinkName)
        XCTAssertTrue(guardedBack.waitForNonExistence(timeout: 5))

        systemBack.tapWhenHittable()
        XCTAssertTrue(editBar.waitForNonExistence(timeout: 5), "Nothing to lose, so Back leaves at once")
        XCTAssertFalse(app.discardChangesButton.exists)
    }

    func test_editDrink_swipeBack_isBlockedOnlyWithChanges() throws {
        openEdit()
        app.typeCustomName(drinkName)
        XCTAssertTrue(guardedBack.waitForExistence(timeout: 5))
        swipeBack()
        XCTAssertFalse(editBar.waitForNonExistence(timeout: 2), "With changes a swipe back stays on Edit Drink")
        XCTAssertFalse(app.discardChangesButton.exists, "A blocked swipe does not ask")

        app.clearCustomName(drinkName)
        XCTAssertTrue(guardedBack.waitForNonExistence(timeout: 5))
        swipeBack()
        XCTAssertTrue(editBar.waitForNonExistence(timeout: 5), "Without changes the same swipe goes back")
    }

    /// At AX5 the keyboard leaves no room for the whole message (seen 2026-12-20, iPhone 18 Pro).
    func test_editDrink_backWhileTyping_closesTheKeyboardBeforeAsking() throws {
        openEdit()
        let name = app.textFields["Custom Name"]
        name.tapWhenHittable()
        name.typeText(drinkName)
        XCTAssertTrue(app.keyboards.firstMatch.exists)

        guardedBack.tapWhenHittable()
        XCTAssertTrue(app.discardChangesButton.waitForExistence(timeout: 5))
        XCTAssertTrue(app.keyboards.firstMatch.waitForNonExistence(timeout: 5), "The question gets the whole screen")
        XCTAssertTrue(app.discardChangesButton.exists, "Closing the keyboard keeps the question open")

        app.cancelDiscardByTappingOutside()
        XCTAssertEqual(name.value as? String, drinkName, "Cancelling keeps the edit")
    }

    // MARK: - Helpers

    private var editBar: XCUIElement { app.navigationBars["Edit Drink"] }
    private var guardedBack: XCUIElement { app.buttons["editDrink.guardedBack"].firstMatch }

    private var systemBack: XCUIElement { editBar.buttons["BackButton"] }

    private func swipeBack() {
        let window = app.windows.firstMatch
        window.coordinate(withNormalizedOffset: CGVector(dx: 0.01, dy: 0.5)).press(
            forDuration: 0.05,
            thenDragTo: window.coordinate(withNormalizedOffset: CGVector(dx: 0.95, dy: 0.5)),
            withVelocity: .fast, thenHoldForDuration: 0
        )
    }

    private func openEdit() {
        app = XCUIApplication.dpMake()
        app.launchArguments += ["-dp_onboarding_done", "YES", "-dp_uitest", "YES", "-dp_uitest_unit", "metric"]
        app.launch()
        app.dpTab("History").tapWhenHittable(timeout: 10)
        app.buttons.matching(NSPredicate(format: "label CONTAINS '500 ml'")).firstMatch
            .tapWhenHittable(timeout: 10)
        XCTAssertTrue(editBar.waitForExistence(timeout: 5))
    }
}
