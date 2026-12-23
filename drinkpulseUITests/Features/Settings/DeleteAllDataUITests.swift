import XCTest

@MainActor
final class DeleteAllDataUITests: XCTestCase {
    var app: XCUIApplication!

    override func setUpWithError() throws {
        continueAfterFailure = false
    }

    func test_deleteAll_confirm_startsOnboarding_withoutAnotherAlert() throws {
        launch()
        assertSeededEventExists()
        let delete = scrollToDeleteAll()
        let versionRow = app.descendants(matching: .any).matching(identifier: "settings.appVersion").firstMatch
        XCTAssertTrue(versionRow.waitForExistence(timeout: 5), "The version footer must close the Settings screen")
        XCTAssertGreaterThanOrEqual(versionRow.frame.minY, delete.frame.maxY,
                                    "The version footer must sit below the Delete All Data row")

        delete.tap()
        let confirm = app.alerts["Delete All Data?"]
        XCTAssertTrue(confirm.waitForExistence(timeout: 5))
        let message = "All drinks, templates, your profile, and recovered and backup copies kept in the app will be "
            + "permanently deleted. Drinks that DrinkPulse added to Apple Health are removed too. "
            + "Setup starts again. This cannot be undone."
        XCTAssertTrue(confirm.staticTexts.matching(NSPredicate(format: "label == %@", message)).firstMatch.exists,
                      "The confirmation says what is deleted and what happens next")
        confirm.buttons["Delete All"].tap()

        // The UI-test Health store is always authorized and holds no samples, so nothing remains.
        assertOnboardingStarts()
        XCTAssertEqual(app.alerts.count, 0, "No second alert may follow a successful delete-all")
    }

    func test_deleteAll_storeFailure_showsErrorAlert_andKeepsHistory() throws {
        launch(failure: "store")
        assertSeededEventExists()
        let delete = scrollToDeleteAll()
        confirmDeleteAll(delete)

        let error = app.alerts["Couldn't Delete All Data"]
        XCTAssertTrue(error.waitForExistence(timeout: 5),
                      "A failed save must show the delete error alert")
        let hint = "Some drinks may already be gone from Apple Health."
        XCTAssertTrue(error.staticTexts.matching(NSPredicate(format: "label CONTAINS %@", hint)).firstMatch.exists)
        error.buttons["OK"].tap()
        XCTAssertTrue(error.waitForNonExistence(timeout: 5), "OK should dismiss the error alert")

        openTab("History")
        XCTAssertTrue(eventRow(containing: "500 ml").waitForExistence(timeout: 10),
                      "A failed delete-all must leave the seeded event in place")
        XCTAssertFalse(getStarted.exists, "Nothing was deleted, so setup does not start again")
    }

    func test_deleteAll_healthFailure_showsOneWarning_thenOnboarding() throws {
        launch(failure: "health")
        confirmDeleteAll(scrollToDeleteAll())
        assertOnboardingStarts(after: "Some Health Data Remains", saying: "could not be removed from Apple Health")
    }

    func test_deleteAll_copiesFailure_showsSomeCopiesRemain_thenOnboarding() throws {
        launch(failure: "copies")
        confirmDeleteAll(scrollToDeleteAll())
        assertOnboardingStarts(after: "Some Copies Remain", saying: "Choose Delete All Data again to remove them.")
    }

    func test_deleteAll_bothFail_showsOneCombinedAlert_thenOnboarding() throws {
        launch(failure: "both")
        confirmDeleteAll(scrollToDeleteAll())
        assertOnboardingStarts(after: "Some Data Remains", saying: "Open the Health app to delete the drinks there.")
    }

    /// A drink logged during a long delete would be lost, and the alert belongs to this screen.
    func test_deleteAll_coversTheApp_whileItRuns() throws {
        launch(failure: "health", extraArguments: ["-dp_uitest_deleteall_slow", "YES"])
        let delete = scrollToDeleteAll()
        delete.tap()
        app.alerts["Delete All Data?"].buttons["Delete All"].tap()

        let cover = app.descendants(matching: .any)["deleteAll.progress"].firstMatch
        XCTAssertTrue(cover.waitForExistence(timeout: 3), "The app says that it is deleting")
        app.coordinate(withNormalizedOffset: CGVector(dx: 0.13, dy: 0.95)).tap()
        assertOnboardingStarts(after: "Some Health Data Remains", saying: "could not be removed from Apple Health")
        XCTAssertFalse(cover.exists)
    }

    /// The row uses the darker red of the app, like Delete Recovered Data, not the red of the system.
    func test_deleteAll_usesTheRedOfTheApp() throws {
        let previous = XCUIDevice.shared.appearance
        defer { XCUIDevice.shared.appearance = previous }
        XCUIDevice.shared.appearance = .light
        launch()
        let frame = settledFrame(of: scrollToDeleteAll())
        let screenshot = app.screenshot()
        let red = ScreenColour(red: 179, green: 38, blue: 30)
        let nearest = try stride(from: frame.minX, to: frame.maxX, by: 1 / 3).map { x in
            try ScreenColour(in: screenshot, at: CGPoint(x: x, y: frame.midY), width: app.frame.width).distance(to: red)
        }.min()
        XCTAssertLessThanOrEqual(try XCTUnwrap(nearest), 8, "The letters should be drawn in the red of the app")
    }

    // MARK: - Helpers (internal: reused by +Onboarding)

    var getStarted: XCUIElement { app.buttons["Get Started"] }

    func launch(failure: String? = nil, extraArguments: [String] = []) {
        app = XCUIApplication.dpMake()
        app.launchArguments += extraArguments + [
            "-dp_onboarding_done", "YES",
            "-dp_uitest", "YES",
            "-dp_uitest_unit", "metric",
        ]
        if let failure { app.launchArguments += ["-dp_uitest_deleteall_failure", failure] }
        app.launch()
    }

    func assertSeededEventExists() {
        openTab("History")
        XCTAssertTrue(eventRow(containing: "500 ml").waitForExistence(timeout: 10),
                      "The seeded '500 ml' event must exist before deleting")
    }

    func scrollToDeleteAll() -> XCUIElement {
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

    /// The frame once the list has stopped scrolling. A row can be hittable while it still moves, and
    /// a screenshot taken later then shows something else at that place.
    func settledFrame(of element: XCUIElement) -> CGRect {
        var frame = element.frame
        for _ in 0..<20 {
            Thread.sleep(forTimeInterval: 0.2)
            let next = element.frame
            if next == frame { return frame }
            frame = next
        }
        return frame
    }

    func confirmDeleteAll(_ delete: XCUIElement) {
        delete.tap()
        let confirm = app.alerts["Delete All Data?"]
        XCTAssertTrue(confirm.waitForExistence(timeout: 5), "Delete-all confirmation should appear")
        confirm.buttons["Delete All"].tap()
        XCTAssertTrue(confirm.waitForNonExistence(timeout: 5), "Confirming should dismiss the confirmation")
    }

    /// The first step of setup covers the app, after one alert with this title when one is expected.
    func assertOnboardingStarts(after title: String? = nil, saying text: String = "") {
        if let title {
            let alert = app.alerts[title]
            XCTAssertTrue(alert.waitForExistence(timeout: 10), "What remains must be said: \(title)")
            XCTAssertEqual(app.alerts.count, 1)
            XCTAssertTrue(alert.staticTexts.matching(NSPredicate(format: "label CONTAINS %@", text)).firstMatch.exists)
            XCTAssertFalse(getStarted.exists, "Setup waits until the user has read the alert")
            alert.buttons["OK"].tap()
            XCTAssertTrue(alert.waitForNonExistence(timeout: 5), "OK should dismiss the alert")
        }
        XCTAssertTrue(getStarted.waitForExistence(timeout: 10), "Setup should start again")
        XCTAssertEqual(app.alerts.count, 0, "One alert at most")
    }

    func openTab(_ name: String) {
        let tab = app.tabBars.buttons[name]
        XCTAssertTrue(tab.waitForExistence(timeout: 10), "\(name) tab should be accessible")
        tab.tap()
    }

    func eventRow(containing substring: String) -> XCUIElement {
        app.buttons.matching(NSPredicate(format: "label CONTAINS %@", substring)).firstMatch
    }
}
