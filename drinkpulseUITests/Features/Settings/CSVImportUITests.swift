import XCTest

/// The DrinkControl import's confirmation and result alerts. `-dp_uitest_sample_csv` feeds the
/// real import path a file with two valid rows and one invalid row, without the system picker.
/// `-dp_uitest_sample_json` does the same for a backup file with one drink and one template.
/// XCTest because of FB25692723 (AGENTS.md, "Framework for UI tests").
@MainActor
final class CSVImportUITests: XCTestCase {
    private var app: XCUIApplication!

    override func setUpWithError() throws {
        continueAfterFailure = false
    }

    func test_csvImport_confirm_showsCountThenResult() throws {
        launchOnDataSection()
        let confirmation = openConfirmation()
        XCTAssertTrue(confirmation.staticTexts["Found 3 drinks. Import all?"].exists,
                      "The confirmation should carry the row count")
        XCTAssertEqual(app.alerts.count, 1, "Exactly one confirmation should be presented")

        confirmation.buttons["Import"].tap()

        let result = app.alerts["Import complete"]
        XCTAssertTrue(result.waitForExistence(timeout: 5),
                      "The result alert should follow the confirmation")
        assertMessage("2 imported\n1 failed", in: result)
        XCTAssertTrue(confirmation.waitForNonExistence(timeout: 3),
                      "The confirmation should be gone once the result shows")

        result.buttons["OK"].tap()
        XCTAssertTrue(result.waitForNonExistence(timeout: 3), "OK should dismiss the result")
    }

    /// The second pass proves both that Cancel imported nothing (no row is a duplicate) and that
    /// Cancel cleared the alert's item, so the confirmation can present again.
    func test_csvImport_cancel_importsNothing_andCanBeStartedAgain() throws {
        launchOnDataSection()
        let confirmation = openConfirmation()
        confirmation.buttons["Cancel"].tap()
        XCTAssertTrue(confirmation.waitForNonExistence(timeout: 3),
                      "Cancel should dismiss the confirmation")
        XCTAssertFalse(app.alerts["Import complete"].waitForExistence(timeout: 2),
                       "Cancel must not show an import result")

        openConfirmation().buttons["Import"].tap()

        let result = app.alerts["Import complete"]
        XCTAssertTrue(result.waitForExistence(timeout: 5), "The second pass should import")
        assertMessage("2 imported\n1 failed", in: result)
    }

    func test_backupImport_resultNamesDrinksAndTemplates() throws {
        launchOnDataSection(sample: "-dp_uitest_sample_json")
        tapImportRow("Import DrinkPulse backup")

        let result = app.alerts["Import complete"]
        XCTAssertTrue(result.waitForExistence(timeout: 5), "A backup file is imported without a confirmation")
        assertMessage("1 imported\n1 template imported", in: result)
        result.buttons["OK"].tap()
        XCTAssertTrue(result.waitForNonExistence(timeout: 3), "OK should dismiss the result")

        tapImportRow("Import DrinkPulse backup")
        XCTAssertTrue(result.waitForExistence(timeout: 5))
        assertMessage("1 skipped (duplicates)\n1 template skipped", in: result)
    }

    // MARK: - Helpers

    private func launchOnDataSection(sample: String = "-dp_uitest_sample_csv") {
        app = XCUIApplication.dpMake()
        app.launchArguments += [
            "-dp_onboarding_done", "YES", "-dp_uitest", "YES", sample, "YES",
        ]
        app.launch()
        let settingsTab = app.tabBars.buttons["Settings"]
        XCTAssertTrue(settingsTab.waitForExistence(timeout: 10),
                      "Settings tab should exist after launch")
        settingsTab.tap()
    }

    private func openConfirmation() -> XCUIElement {
        tapImportRow("Import from DrinkControl")
        let confirmation = app.alerts["Import from DrinkControl"]
        XCTAssertTrue(confirmation.waitForExistence(timeout: 5),
                      "A readable CSV should ask for confirmation")
        return confirmation
    }

    private func tapImportRow(_ label: String) {
        let importButton = app.buttons[label]
        if !importButton.waitForExistence(timeout: 3) { app.swipeUp() }
        XCTAssertTrue(importButton.waitForExistence(timeout: 5), "\(label) should be visible in the Data section")
        importButton.tap()
    }

    private func assertMessage(_ message: String, in alert: XCUIElement) {
        let labels = alert.staticTexts.allElementsBoundByIndex.map(\.label)
        XCTAssertTrue(labels.contains(message), "Expected '\(message)', got \(labels)")
    }
}
