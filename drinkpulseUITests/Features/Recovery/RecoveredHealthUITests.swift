import XCTest

/// Plan 15-04 Task 2: the question about Apple Health after a restore. The UI-test Health store is
/// always authorized and counts its samples. A readable copy brings three new drinks.
@MainActor
final class RecoveredHealthUITests: RecoveryUITestCase {

    private var addToHealth: XCUIElement { app.buttons["recovered.health.add"] }
    private var status: XCUIElement { app.descendants(matching: .any)["recovered.health.status"].firstMatch }
    private var sampleCount: XCUIElement { app.descendants(matching: .any)["dp_health_sample_count"].firstMatch }

    func test_restore_asksForHealth_andAddWritesTheRestoredDrinks() {
        restore()
        XCTAssertTrue(app.staticTexts["Add the restored drinks to Apple Health?"].waitForExistence(timeout: 5))
        XCTAssertTrue(app.buttons["recovered.health.notNow"].exists)
        XCTAssertEqual(sampleCount.label, "0", "Nothing is written before the tap")
        addToHealth.tap()

        XCTAssertTrue(status.waitForExistence(timeout: 10))
        XCTAssertEqual(status.label, "Added to Apple Health.")
        XCTAssertEqual(sampleCount.label, "3", "The three restored drinks, not the two that were in the app")
        XCTAssertFalse(addToHealth.exists, "The question is answered")
        XCTAssertEqual(value("recovered.added"), "3", "The summary stays")
    }

    func test_restore_notNow_writesNothing() {
        restore()
        let notNow = app.buttons["recovered.health.notNow"]
        XCTAssertTrue(notNow.waitForExistence(timeout: 5))
        notNow.tap()
        XCTAssertTrue(notNow.waitForNonExistence(timeout: 5), "Not Now removes the question")
        XCTAssertFalse(status.exists)
        XCTAssertEqual(value("recovered.added"), "3", "The summary stays")
        goBack(to: "Today")
        XCTAssertEqual(sampleCount.label, "0")
    }

    func test_health_failure_showsTryAgain_thenSucceeds() {
        restore(extraArguments: ["-dp_uitest_recovery_health_failure", "YES"])
        XCTAssertTrue(addToHealth.waitForExistence(timeout: 5))
        addToHealth.tap()
        XCTAssertTrue(status.waitForExistence(timeout: 10))
        XCTAssertEqual(status.label, "Some drinks couldn't be added to Apple Health.")
        XCTAssertEqual(sampleCount.label, "2", "One of the three failed")

        app.buttons["recovered.health.retry"].tap()
        XCTAssertTrue(app.buttons["recovered.health.retry"].waitForNonExistence(timeout: 10))
        XCTAssertEqual(status.label, "Added to Apple Health.")
        XCTAssertEqual(sampleCount.label, "3", "Only the missing one was added")
    }

    /// The tab bar is hidden here, so only a tap on the weekly summary leads to another tab.
    func test_question_isStillThere_afterAWeeklySummaryTap() {
        restore(extraArguments: ["-dp_uitest_warm_weekly_tap", "YES"])
        XCTAssertTrue(addToHealth.waitForExistence(timeout: 5))
        XCUIDevice.shared.press(.home)
        XCTAssertTrue(app.wait(for: .runningBackground, timeout: 10))
        app.activate()
        XCTAssertTrue(app.navigationBars["Insights"].waitForExistence(timeout: 10), "The tap leads to Insights")
        openTab("Today")

        XCTAssertTrue(addToHealth.waitForExistence(timeout: 5), "The user has not answered yet")
        addToHealth.tap()
        XCTAssertTrue(status.waitForExistence(timeout: 10))
        XCTAssertEqual(sampleCount.label, "3")
    }

    func test_restore_withoutHealthWriting_asksNothing() {
        restore(writesToHealth: false)
        XCTAssertFalse(addToHealth.waitForExistence(timeout: 2))
    }

    private func restore(writesToHealth: Bool = true, extraArguments: [String] = []) {
        launch(.readable, extraArguments: extraArguments + ["-dp_health_write_enabled", writesToHealth ? "YES" : "NO"])
        let card = app.buttons["today.recoveredData"]
        XCTAssertTrue(card.waitForExistence(timeout: 15))
        card.tap()
        let restore = app.buttons["recovered.restore"]
        XCTAssertTrue(restore.waitForExistence(timeout: 5))
        restore.tap()
        XCTAssertEqual(value("recovered.added"), "3")
    }
}
