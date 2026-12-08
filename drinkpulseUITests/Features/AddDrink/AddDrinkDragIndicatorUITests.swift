import XCTest

/// Regression: closing the Add Drink sheet and quickly reopening it sometimes left the sheet
/// without its drag indicator (grabber). The presentation modifiers now live on the root content
/// view inside the sheet's NavigationStack; this pins the open, close, immediate reopen flow.
@MainActor
final class AddDrinkDragIndicatorUITests: XCTestCase {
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

    func test_addDrinkSheet_reopenedImmediately_stillShowsDragIndicator() throws {
        launchApp()

        let tab = app.tabBars.buttons[UITestTabs.today]
        XCTAssertTrue(tab.waitForExistence(timeout: 10), "Today tab should be accessible after launch")
        tab.tap()

        openAddDrinkSheet()
        assertGrabber(message: "First open should show the sheet drag indicator")

        for iteration in 1...3 {
            let cancel = app.navigationBars["Add Drink"].buttons["Cancel"]
            XCTAssertTrue(cancel.waitForExistence(timeout: 5), "Cancel should be present (iteration \(iteration))")
            cancel.tap()

            // No wait for the sheet to disappear: reopening right away is the race under test.
            openAddDrinkSheet()
            assertGrabber(message: "Reopen \(iteration) should show the sheet drag indicator")
        }
    }

    private func openAddDrinkSheet() {
        let addButton = app.buttons["Add Drink"]
        XCTAssertTrue(addButton.waitForExistence(timeout: 5), "Add Drink button should be visible")
        addButton.tap()
        XCTAssertTrue(app.navigationBars["Add Drink"].waitForExistence(timeout: 5),
                      "Add Drink navigation bar should appear")
    }

    private func assertGrabber(message: String) {
        XCTAssertTrue(app.buttons["Sheet Grabber"].waitForExistence(timeout: 5), message)
    }
}
