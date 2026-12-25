import XCTest

@MainActor
final class ExportUITests: XCTestCase {
    private var app: XCUIApplication!

    override func setUpWithError() throws {
        continueAfterFailure = false
    }

    private func launchApp(extraArguments: [String] = []) {
        app = XCUIApplication.dpMake()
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
        let pattern = #"drinkpulse-backup-\d{4}-\d{2}-\d{2}_\d{2}-\d{2}-\d{2}"#
        XCTAssertNotNil(proposedName.range(of: pattern, options: .regularExpression),
                        "Save panel should propose a name with date and time, got '\(proposedName)'")

        tapSaveButton()

        let successAlert = app.alerts["Export complete"]
        XCTAssertTrue(successAlert.waitForExistence(timeout: 10),
                      "An 'Export complete' alert should appear after a successful save")
        // Plan 0043 review focus 2: modifiers on a Form Section must present once, not per row.
        XCTAssertEqual(app.alerts.count, 1, "Exactly one 'Export complete' alert should be presented")
        XCTAssertTrue(successAlert.staticTexts["Your backup was saved."].exists, "No drink was left out")
        successAlert.buttons.firstMatch.tap()
        XCTAssertTrue(successAlert.waitForNonExistence(timeout: 3),
                      "Dismissing the alert should leave no second copy behind")
    }

    /// Regression: the name held only the date, so a second backup on the same day asked to replace
    /// the first. That system prompt would keep the success alert from appearing.
    func test_export_twiceOnOneDay_savesBothWithoutAskingToReplace() throws {
        launchApp()
        openDataSection()

        for attempt in 1...2 {
            app.buttons["Export All Data"].tap()
            XCTAssertTrue(app.textFields["DOCPicker.filenameTextField"].waitForExistence(timeout: 8),
                          "The save panel should present for export \(attempt)")
            tapSaveButton()

            let successAlert = app.alerts["Export complete"]
            XCTAssertTrue(successAlert.waitForExistence(timeout: 10),
                          "Export \(attempt) should be saved without a question about replacing a file")
            successAlert.buttons.firstMatch.tap()
            XCTAssertTrue(successAlert.waitForNonExistence(timeout: 3), "OK should dismiss the alert")
        }
    }

    /// Quick 261222-o0p: a drink with an infinite volume no longer blocks the backup.
    func test_export_withAnInfiniteVolume_saysHowManyDrinksWereLeftOut() throws {
        launchApp(extraArguments: ["-dp_uitest_dataset", "infiniteamount"])
        openDataSection()
        app.buttons["Export All Data"].tap()
        XCTAssertTrue(app.textFields["DOCPicker.filenameTextField"].waitForExistence(timeout: 8),
                      "The save panel should present")
        tapSaveButton()

        let successAlert = app.alerts["Export complete"]
        XCTAssertTrue(successAlert.waitForExistence(timeout: 10), "The backup should be saved")
        let message = successAlert.staticTexts.containing(NSPredicate(format: "label CONTAINS 'Left out: 1'"))
        XCTAssertTrue(message.firstMatch.exists, "The alert should say that one drink was left out")
    }

    func test_export_dismissWithoutSaving_showsNoFailureAlert() throws {
        launchApp()
        openDataSection()
        app.buttons["Export All Data"].tap()

        // System UI, matched by identifier. The picker may open as a folder browser without
        // DOCPicker.filenameTextField (seen 2026-12-09), so its bar is the presence signal.
        let navBar = app.navigationBars["FullDocumentManagerViewControllerNavigationBar"]
        XCTAssertTrue(navBar.waitForExistence(timeout: 20),
                      "Save panel should present before dismissal")

        app.swipeDown(velocity: .fast)
        XCTAssertTrue(navBar.waitForNonExistence(timeout: 5),
                      "Swiping down should dismiss the save panel")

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

    /// Audit S2: an unreadable DrinkControl CSV must tell the user, not silently do nothing.
    /// The hook feeds the real importer path a URL whose read fails.
    func test_csvImport_unreadableFile_showsImportError_andNoConfirmation() throws {
        launchApp(extraArguments: ["-dp_uitest_force_unreadable_csv", "YES"])
        openDataSection()

        let importButton = app.buttons["Import from DrinkControl"]
        if !importButton.waitForExistence(timeout: 3) { app.swipeUp() }
        XCTAssertTrue(importButton.waitForExistence(timeout: 5),
                      "DrinkControl import row should be visible in the Data section")
        importButton.tap()

        let errorAlert = app.alerts["Import Failed"]
        XCTAssertTrue(errorAlert.waitForExistence(timeout: 5),
                      "An unreadable CSV should show the 'Import Failed' alert")
        XCTAssertTrue(
            errorAlert.staticTexts[
                "The file could not be read. It may be corrupted or in an unsupported format."
            ].exists,
            "The alert should carry the decode-failure message"
        )
        XCTAssertEqual(app.alerts.count, 1, "Exactly one alert should be on screen")
        XCTAssertFalse(app.alerts["Import from DrinkControl"].exists,
                       "No 'Import all?' confirmation may appear for an unreadable file")

        errorAlert.buttons.firstMatch.tap()
        XCTAssertTrue(errorAlert.waitForNonExistence(timeout: 3), "OK should dismiss the alert")
    }

    /// Audit S3: the Data section tells the user, without any tap, that exported files
    /// contain health data.
    func test_dataSection_showsHealthDataWarning() throws {
        launchApp()
        let settingsTab = app.tabBars.buttons["Settings"]
        XCTAssertTrue(settingsTab.waitForExistence(timeout: 10),
                      "Settings tab should exist after launch")
        settingsTab.tap()

        let warning = app.staticTexts["Exported files contain your health data, so keep them somewhere private."]
        var swipes = 0
        while !warning.exists && swipes < 5 {
            app.swipeUp()
            swipes += 1
        }
        XCTAssertTrue(warning.waitForExistence(timeout: 3),
                      "The Data section should show the health-data warning")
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
}
