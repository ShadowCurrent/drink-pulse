import XCTest

@MainActor
final class DeleteAllDataUITests: XCTestCase {
    private var app: XCUIApplication!

    override func setUpWithError() throws {
        continueAfterFailure = false
    }

    func test_deleteAll_confirm_emptiesHistory_andLeavesNoAlert() throws {
        launch()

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

    func test_deleteAll_storeFailure_showsErrorAlert_andKeepsHistory() throws {
        launch(failure: "store")
        assertSeededEventExists()
        let delete = scrollToDeleteAll()
        confirmDeleteAll(delete)

        let error = app.alerts["Couldn't Delete All Data"]
        XCTAssertTrue(error.waitForExistence(timeout: 5),
                      "A failed save must show the delete error alert")
        error.buttons["OK"].tap()
        XCTAssertTrue(error.waitForNonExistence(timeout: 5), "OK should dismiss the error alert")

        openTab("History")
        XCTAssertTrue(eventRow(containing: "500 ml").waitForExistence(timeout: 10),
                      "A failed delete-all must leave the seeded event in place")
    }

    func test_deleteAll_healthFailure_showsHealthWarning_andStillEmptiesHistory() throws {
        launch(failure: "health")
        assertSeededEventExists()
        let delete = scrollToDeleteAll()
        confirmDeleteAll(delete)

        let warning = app.alerts["Some Health Data Remains"]
        XCTAssertTrue(warning.waitForExistence(timeout: 5),
                      "A failed Health removal must show the Health warning")
        warning.buttons["OK"].tap()
        XCTAssertTrue(warning.waitForNonExistence(timeout: 5), "OK should dismiss the Health warning")

        openTab("History")
        XCTAssertTrue(app.staticTexts["No Drinks Yet"].waitForExistence(timeout: 10),
                      "App data must still be deleted when Health removal fails")
    }

    /// The row uses the darker red of the app, like Delete Recovered Data, not the red of the system.
    func test_deleteAll_usesTheRedOfTheApp() throws {
        let previous = XCUIDevice.shared.appearance
        defer { XCUIDevice.shared.appearance = previous }
        XCUIDevice.shared.appearance = .light
        launch()
        let frame = scrollToDeleteAll().frame
        let screenshot = app.screenshot()
        let red = ScreenColour(red: 179, green: 38, blue: 30)
        let nearest = try stride(from: frame.minX, to: frame.maxX, by: 1 / 3).map { x in
            try ScreenColour(in: screenshot, at: CGPoint(x: x, y: frame.midY), width: app.frame.width).distance(to: red)
        }.min()
        XCTAssertLessThanOrEqual(try XCTUnwrap(nearest), 8, "The letters should be drawn in the red of the app")
    }

    private func launch(failure: String? = nil) {
        app = XCUIApplication.dpMake()
        app.launchArguments += [
            "-dp_onboarding_done", "YES",
            "-dp_uitest", "YES",
            "-dp_uitest_unit", "metric",
        ]
        if let failure { app.launchArguments += ["-dp_uitest_deleteall_failure", failure] }
        app.launch()
    }

    private func assertSeededEventExists() {
        openTab("History")
        XCTAssertTrue(eventRow(containing: "500 ml").waitForExistence(timeout: 10),
                      "The seeded '500 ml' event must exist before deleting")
    }

    private func scrollToDeleteAll() -> XCUIElement {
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
        return delete
    }

    private func confirmDeleteAll(_ delete: XCUIElement) {
        delete.tap()
        let confirm = app.alerts["Delete All Data?"]
        XCTAssertTrue(confirm.waitForExistence(timeout: 5), "Delete-all confirmation should appear")
        confirm.buttons["Delete All"].tap()
        XCTAssertTrue(confirm.waitForNonExistence(timeout: 5), "Confirming should dismiss the confirmation")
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
