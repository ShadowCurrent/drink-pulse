import XCTest

/// Plan 15-03: a recovered copy from Settings to the end, on synthetic copies that the launch
/// argument `-dp_uitest_recovery` writes into a temporary folder. The live store holds two of the
/// drinks of a readable copy; the copy has three more and one that cannot be restored.
@MainActor
final class RecoveredDataUITests: XCTestCase {
    private var app: XCUIApplication!

    override func setUpWithError() throws {
        continueAfterFailure = false
    }

    func test_settings_restoreFromACopy_showsSummary_andLeavesAQuietRow() {
        launch(.readable)
        openSettings()
        let row = app.buttons["settings.recoveredData"]
        XCTAssertTrue(row.waitForExistence(timeout: 10), "Settings shows the copy")
        XCTAssertLessThan(row.frame.maxY, app.staticTexts["Profile"].firstMatch.frame.minY, "The section is the first one")
        XCTAssertTrue(row.label.hasPrefix("6 Drinks"), row.label)
        row.tap()

        XCTAssertEqual(value("recovered.new"), "3")
        XCTAssertEqual(value("recovered.existing"), "2")
        XCTAssertEqual(value("recovered.rejected"), "1")
        let restore = app.buttons["recovered.restore"]
        XCTAssertEqual(restore.label, "Restore 3 Drinks")
        restore.tap()

        XCTAssertEqual(value("recovered.added"), "3")
        XCTAssertEqual(value("recovered.skipped"), "2")
        XCTAssertFalse(restore.exists, "The summary replaces the button")
        // The Settings row that opened the screen is gone now; the screen must stay all the same.
        XCTAssertFalse(app.navigationBars["Settings"].waitForExistence(timeout: 2), "The screen stays until the user leaves")
        XCTAssertTrue(app.navigationBars["Recovered Data"].exists)

        goBack()
        XCTAssertTrue(row.waitForNonExistence(timeout: 5), "A handled copy has no section")
        let quiet = scrolledTo("settings.recoveredData.handled")
        XCTAssertTrue(quiet.label.contains("6 drinks. Deleted after"), quiet.label)

        openTab("History")
        XCTAssertTrue(historyRow("440 ml").waitForExistence(timeout: 10), "A restored drink is in the history")
    }

    func test_secondRestore_offersNothingNew() {
        launch(.readable)
        openCopy()
        app.buttons["recovered.restore"].tap()
        XCTAssertEqual(value("recovered.added"), "3")
        goBack()

        scrolledTo("settings.recoveredData.handled").tap()
        XCTAssertEqual(value("recovered.new"), "0")
        XCTAssertEqual(value("recovered.existing"), "5")
        XCTAssertFalse(app.buttons["recovered.restore"].exists, "Nothing to add, so no button")
        XCTAssertTrue(app.staticTexts["There is nothing new to restore from this copy."].exists)
    }

    // MARK: - Helpers

    private enum Scenario: String {
        case readable, unreadable, several, handled, empty
    }

    private func launch(_ scenario: Scenario, extraArguments: [String] = []) {
        app = XCUIApplication.dpMake()
        app.launchArguments += extraArguments + [
            "-dp_uitest", "YES", "-dp_onboarding_done", "YES", "-dp_uitest_recovery", scenario.rawValue,
        ]
        app.launch()
    }

    private func openTab(_ name: String) {
        let tab = app.dpTab(name)
        XCTAssertTrue(tab.waitForExistence(timeout: 15), "\(name) tab should exist")
        tab.tap()
    }

    private func openSettings() {
        openTab("Settings")
        XCTAssertTrue(app.navigationBars["Settings"].waitForExistence(timeout: 10))
    }

    private func openCopy() {
        openSettings()
        let row = app.buttons["settings.recoveredData"]
        XCTAssertTrue(row.waitForExistence(timeout: 10), "Settings shows the copy")
        row.tap()
        XCTAssertTrue(app.navigationBars["Recovered Data"].waitForExistence(timeout: 5))
    }

    private func goBack() {
        app.navigationBars["Recovered Data"].buttons.element(boundBy: 0).tap()
        XCTAssertTrue(app.navigationBars["Settings"].waitForExistence(timeout: 5), "Back leads to Settings")
    }

    private func value(_ identifier: String) -> String? {
        let row = app.descendants(matching: .any)[identifier].firstMatch
        XCTAssertTrue(row.waitForExistence(timeout: 5), "\(identifier) should be on the screen")
        return row.value as? String
    }

    @discardableResult
    private func scrolledTo(_ identifier: String) -> XCUIElement {
        let element = app.descendants(matching: .any)[identifier].firstMatch
        for _ in 0..<8 where !(element.exists && element.isHittable) { app.swipeUp() }
        XCTAssertTrue(element.isHittable, "\(identifier) should be reachable by scrolling")
        return element
    }

    private func historyRow(_ text: String) -> XCUIElement {
        app.buttons.matching(NSPredicate(format: "label CONTAINS %@", text)).firstMatch
    }
}
