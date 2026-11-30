import XCTest

@MainActor
final class ExportUITests: XCTestCase {
    private var app: XCUIApplication!

    override func setUpWithError() throws {
        continueAfterFailure = false
    }

    private func launchApp(extraArguments: [String] = []) {
        app = XCUIApplication()
        app.launchArguments += ["-dp_onboarding_done", "YES", "-dp_uitest", "YES"] + extraArguments
        app.launch()
    }

    func test_export_presentsSavePanel_andConfirmsOnSave() throws {
        launchApp()
        openDataSection()

        let exportButton = app.buttons["Export All Data"]
        XCTAssertTrue(exportButton.waitForExistence(timeout: 5),
                      "Export row should be visible in the Data section")
        exportButton.tap()

        let filenameField = app.textFields["DOCPicker.filenameTextField"]
        XCTAssertTrue(filenameField.waitForExistence(timeout: 8),
                      "The fileExporter save panel should present after tapping Export")
        let proposedName = filenameField.value as? String ?? ""
        XCTAssertTrue(proposedName.contains("drinkpulse-backup"),
                      "Save panel should propose the backup file name, got '\(proposedName)'")

        tapSaveButton()

        let successAlert = app.alerts["Export complete"]
        XCTAssertTrue(waitForSuccessConfirmingReplaceIfNeeded(successAlert),
                      "An 'Export complete' alert should appear after a successful save")
        // Plan 0043 review focus 2: modifiers on a Form Section must present once, not per row.
        XCTAssertEqual(app.alerts.count, 1, "Exactly one 'Export complete' alert should be presented")
        successAlert.buttons.firstMatch.tap()
        XCTAssertTrue(successAlert.waitForNonExistence(timeout: 3),
                      "Dismissing the alert should leave no second copy behind")
    }

    func test_export_dismissWithoutSaving_showsNoFailureAlert() throws {
        launchApp()
        openDataSection()
        app.buttons["Export All Data"].tap()

        let filenameField = app.textFields["DOCPicker.filenameTextField"]
        XCTAssertTrue(filenameField.waitForExistence(timeout: 8),
                      "Save panel should present before dismissal")

        app.swipeDown(velocity: .fast)

        XCTAssertFalse(app.alerts["Export Failed"].waitForExistence(timeout: 3),
                       "Dismissing the save panel must not surface a failure alert")
        XCTAssertFalse(app.alerts["Export complete"].exists,
                       "Dismissing without saving must not surface a success alert")
    }

    /// Audit S1: a failed fetch must never produce an (empty) backup. The hook makes the
    /// export fetch throw; the user sees the failure alert and no save panel appears.
    func test_exportFetchFailure_showsErrorAlert_andNeverPresentsSavePanel() throws {
        launchApp(extraArguments: ["-dp_uitest_force_export_fetch_failure", "YES"])
        openDataSection()

        let exportButton = app.buttons["Export All Data"]
        XCTAssertTrue(exportButton.waitForExistence(timeout: 5),
                      "Export row should be visible in the Data section")
        exportButton.tap()

        let errorAlert = app.alerts["Export Failed"]
        XCTAssertTrue(errorAlert.waitForExistence(timeout: 5),
                      "A failed export fetch should show the 'Export Failed' alert")
        XCTAssertTrue(
            errorAlert.staticTexts["Couldn't create the backup file. Please try again."].exists,
            "The alert should carry the export failure message"
        )
        let filenameField = app.textFields["DOCPicker.filenameTextField"]
        XCTAssertFalse(filenameField.exists,
                       "The save panel must not present while the failure alert is up")

        errorAlert.buttons.firstMatch.tap()
        XCTAssertTrue(errorAlert.waitForNonExistence(timeout: 3), "OK should dismiss the alert")
        XCTAssertFalse(filenameField.waitForExistence(timeout: 2),
                       "The save panel must not present after the failure alert is dismissed")
    }

    // MARK: - Helpers

    private func openDataSection() {
        let settingsTab = app.tabBars.buttons["Settings"]
        XCTAssertTrue(settingsTab.waitForExistence(timeout: 10),
                      "Settings tab should exist after launch")
        settingsTab.tap()

        let exportButton = app.buttons["Export All Data"]
        if !exportButton.waitForExistence(timeout: 3) {
            app.swipeUp()
        }
    }

    private func tapSaveButton() {
        let navBar = app.navigationBars["FullDocumentManagerViewControllerNavigationBar"]
        XCTAssertTrue(navBar.waitForExistence(timeout: 3),
                      "Document picker navigation bar should be present")
        let buttons = navBar.buttons
        let save = buttons.element(boundBy: buttons.count - 1)
        XCTAssertTrue(save.exists, "Save button should exist in the picker nav bar")
        save.tap()
    }

    private func waitForSuccessConfirmingReplaceIfNeeded(_ successAlert: XCUIElement) -> Bool {
        let deadline = Date().addingTimeInterval(10)
        while Date() < deadline {
            if successAlert.exists { return true }
            let systemAlert = app.alerts.firstMatch
            if systemAlert.exists, !successAlert.exists, systemAlert.buttons.count > 1 {
                systemAlert.buttons.element(boundBy: 0).tap()
            }
            usleep(300_000)
        }
        return successAlert.exists
    }
}
