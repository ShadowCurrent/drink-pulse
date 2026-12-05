import XCTest

@MainActor
final class DeleteAllDataUITests: XCTestCase {
    private var app: XCUIApplication!

    override func setUpWithError() throws {
        continueAfterFailure = false
    }

    func test_deleteAll_confirm_emptiesHistory_andLeavesNoAlert() throws {
        app = XCUIApplication()
        app.launchArguments += [
            "-dp_onboarding_done", "YES",
            "-dp_uitest", "YES",
            "-dp_uitest_unit", "metric",
        ]
        app.launch()

        openTab("History")
        XCTAssertTrue(eventRow(containing: "500 ml").waitForExistence(timeout: 10),
                      "The seeded '500 ml' event must exist before deleting, so its absence later means something")

        openTab("Settings")
        XCTAssertTrue(app.navigationBars["Settings"].waitForExistence(timeout: 5),
                      "Settings navigation bar should appear")
        let delete = app.buttons["Delete All Data"]
        var swipes = 0
        while !(delete.exists && delete.isHittable) && swipes < 8 {
            app.collectionViews.firstMatch.swipeUp()
            swipes += 1
        }
        XCTAssertTrue(delete.isHittable, "Delete All Data row should be reachable by scrolling")
        delete.tap()

        let alert = app.alerts["Delete All Data?"]
        XCTAssertTrue(alert.waitForExistence(timeout: 5), "Delete-all confirmation should appear")
        XCTAssertEqual(app.alerts.count, 1, "Exactly one confirmation alert should be presented")
        alert.buttons["Delete All"].tap()

        XCTAssertTrue(alert.waitForNonExistence(timeout: 5), "Confirming should dismiss the alert")
        // The success path must show neither the error nor the Health warning (the UI-test
        // Health store is always authorized and holds no samples).
        XCTAssertFalse(app.alerts.firstMatch.waitForExistence(timeout: 2),
                       "No second alert may follow a successful delete-all")

        let versionRow = app.descendants(matching: .any)
            .matching(identifier: "settings.appVersion").firstMatch
        XCTAssertTrue(versionRow.waitForExistence(timeout: 5),
                      "The version footer must still close the Settings screen")
        XCTAssertGreaterThanOrEqual(versionRow.frame.minY, delete.frame.maxY,
                                    "The version footer must still sit below the Delete All Data row")

        openTab("History")
        XCTAssertTrue(app.staticTexts["No Drinks Yet"].waitForExistence(timeout: 10),
                      "History should show the empty state after delete-all")
        XCTAssertFalse(eventRow(containing: "500 ml").exists,
                       "The seeded '500 ml' event must be gone after delete-all")
    }

    private func openTab(_ name: String) {
        let tab = app.tabBars.buttons[name]
        XCTAssertTrue(tab.waitForExistence(timeout: 10), "\(name) tab should be accessible")
        tab.tap()
    }

    private func eventRow(containing substring: String) -> XCUIElement {
        app.buttons.matching(NSPredicate(format: "label CONTAINS %@", substring)).firstMatch
    }
}
