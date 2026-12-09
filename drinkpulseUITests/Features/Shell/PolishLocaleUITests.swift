import XCTest

/// Small Polish-locale suite (UIT-03, D-13, PITFALLS L3-b).
///
/// The app is English-only, so app strings stay English under `(pl)`; this suite proves that
/// system UI and locale-sensitive output still work under `pl_PL` after the English launch
/// helper pinned every other UI test to `en_US`. It is an XCTest class, not a Swift Testing
/// suite, because Apple's XCTest overview says to continue to use XCTest for UI tests.
@MainActor
final class PolishLocaleUITests: XCTestCase {
    var app: XCUIApplication!

    override func setUpWithError() throws {
        continueAfterFailure = false
    }

    /// Launches the app pinned to `(pl)` / `pl_PL` with the onboarding-done and seeding hooks.
    func launch(extraArguments: [String] = []) {
        launch(baseArguments: ["-dp_onboarding_done", "YES", "-dp_uitest", "YES"] + extraArguments)
    }

    /// Launches the app pinned to `(pl)` / `pl_PL` with exactly `baseArguments`.
    func launch(baseArguments: [String]) {
        app = XCUIApplication.dpMake(locale: .polish)
        app.launchArguments += baseArguments
        app.launch()
    }

    // MARK: - Export save panel (out-of-process system UI)

    func test_export_underPolishLocale_savesThroughPanelByIdentifierAndPosition() throws {
        launch()
        let settingsTab = app.tabBars.buttons["Settings"]
        XCTAssertTrue(settingsTab.waitForExistence(timeout: 10),
                      "Settings tab should exist after launch")
        settingsTab.tap()

        let exportButton = app.buttons["Export All Data"]
        if !exportButton.waitForExistence(timeout: 3) { app.swipeUp() }
        XCTAssertTrue(exportButton.waitForExistence(timeout: 5),
                      "Export row should be visible in the Data section")
        exportButton.tap()

        // System UI: matched by accessibility identifier, never by a localized label. The
        // picker may open as a folder browser without the filename field (seen under pl_PL on
        // the second run), so the bar is the presence signal and the field is checked when shown.
        let navBar = app.navigationBars["FullDocumentManagerViewControllerNavigationBar"]
        XCTAssertTrue(navBar.waitForExistence(timeout: 20),
                      "The fileExporter save panel should present under pl_PL")
        let filenameField = app.textFields["DOCPicker.filenameTextField"]
        if filenameField.exists {
            let proposedName = filenameField.value as? String ?? ""
            XCTAssertTrue(proposedName.contains("drinkpulse-backup"),
                          "Save panel should propose the backup file name, got '\(proposedName)'")
        }

        // System UI: Save is the last button of the picker bar, matched by position.
        let buttons = navBar.buttons
        let save = buttons.element(boundBy: buttons.count - 1)
        XCTAssertTrue(save.exists, "Save button should exist in the picker nav bar")
        save.tap()

        let successAlert = app.alerts["Export complete"]
        XCTAssertTrue(waitForSuccessConfirmingReplaceIfNeeded(successAlert),
                      "An 'Export complete' alert should appear after saving under pl_PL")
    }

    // MARK: - Onboarding default unit under pl_PL

    func test_onboarding_underPolishLocale_defaultsToMillilitres() throws {
        launch(baseArguments: ["-dp_uitest", "YES", "-dp_force_onboarding", "YES"])

        let welcomeGetStarted = app.buttons["Get Started"]
        XCTAssertTrue(welcomeGetStarted.waitForExistence(timeout: 10),
                      "Welcome step 'Get Started' button should appear at launch")
        welcomeGetStarted.tap()

        OnboardingWalk.chooseSex("Female", in: app)
        for step in ["Profile", "Guideline"] {
            let continueButton = app.buttons["Continue"]
            XCTAssertTrue(continueButton.waitForExistence(timeout: 5),
                          "\(step) step 'Continue' button should appear")
            continueButton.tap()
        }
        let healthDone = app.buttons["Done"]
        XCTAssertTrue(healthDone.waitForExistence(timeout: 5),
                      "Apple Health step 'Done' button should appear")
        healthDone.tap()

        let settingsTab = app.tabBars.buttons["Settings"]
        XCTAssertTrue(settingsTab.waitForExistence(timeout: 10),
                      "Tab bar should appear after onboarding completion")
        settingsTab.tap()
        let volumeUnitPicker = app.buttons.matching(
            NSPredicate(format: "label CONTAINS 'Millilitres' OR label CONTAINS 'fl oz'")
        ).firstMatch
        XCTAssertTrue(volumeUnitPicker.waitForExistence(timeout: 5),
                      "Volume unit picker should be visible in Settings")
        XCTAssertTrue(volumeUnitPicker.label.contains("Millilitres"),
                      "pl_PL should default to millilitres; picker label was '\(volumeUnitPicker.label)'")
    }

    // MARK: - Add Drink Cancel (in-process system-provided label)

    func test_addDrinkCancel_underPolishLocale_dismissesSheet() throws {
        launch()
        let history = app.tabBars.buttons["History"]
        XCTAssertTrue(history.waitForExistence(timeout: 10), "History tab should exist")
        history.tap()
        let addButton = app.buttons["Add Drink"]
        XCTAssertTrue(addButton.waitForExistence(timeout: 5), "Add Drink button should exist")
        addButton.tap()

        // The cancel control is a system-provided role label (`Button(role: .cancel)`), so it
        // is matched by position: the leading button of the app-titled bar (UIT-03, D-14).
        let cancel = app.navigationBars["Add Drink"].buttons.element(boundBy: 0)
        XCTAssertTrue(cancel.waitForExistence(timeout: 5),
                      "Add Drink sheet should offer its cancel control under pl_PL")
        cancel.tap()
        XCTAssertTrue(app.navigationBars["Add Drink"].waitForNonExistence(timeout: 5),
                      "The Add Drink sheet should be dismissed after cancelling under pl_PL")
    }

    // MARK: - Helpers

    /// Waits up to 10 s for `successAlert`, confirming a system replace alert by position.
    ///
    /// Each iteration is a bounded condition wait on the success alert (D-15), no fixed pause.
    private func waitForSuccessConfirmingReplaceIfNeeded(_ successAlert: XCUIElement) -> Bool {
        let deadline = Date().addingTimeInterval(10)
        while Date() < deadline {
            if successAlert.waitForExistence(timeout: 1) { return true }
            let systemAlert = app.alerts.firstMatch
            if systemAlert.exists, !successAlert.exists, systemAlert.buttons.count > 1 {
                systemAlert.buttons.element(boundBy: 0).tap()
            }
        }
        return successAlert.exists
    }
}
