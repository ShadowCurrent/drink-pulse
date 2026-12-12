import XCTest

@MainActor
final class StartupErrorUITests: XCTestCase {

    override func setUpWithError() throws {
        continueAfterFailure = false
    }

    func test_storeFailure_showsFullScreenErrorWithRetryAndDiagnosticAction() throws {
        let app = launchWithForcedStoreFailure()

        XCTAssertTrue(app.buttons["Retry loading your data"].waitForExistence(timeout: 10),
                      "Retry button should appear when the container fails to open")
        XCTAssertTrue(app.staticTexts["Couldn't Load Your Data"].exists,
                      "The error screen's title should be visible")
        XCTAssertTrue(app.buttons["Share diagnostic details for troubleshooting"].exists,
                      "Share Diagnostic Details action should be visible")

        XCTAssertFalse(app.tabBars.buttons[UITestTabs.today].exists,
                       "The tab bar must not be reachable behind the error screen")
        XCTAssertFalse(app.buttons["Get Started"].exists,
                       "Onboarding's Welcome step must not be reachable behind the error screen")
    }

    func test_retryButton_reattemptsFullSequence_andReturnsToErrorScreenOnRepeatedFailure() throws {
        let app = launchWithForcedStoreFailure()

        let retry = app.buttons["Retry loading your data"]
        XCTAssertTrue(retry.waitForExistence(timeout: 10),
                      "Retry button should appear at launch")
        retry.tap()

        XCTAssertTrue(app.buttons["Retry loading your data"].waitForExistence(timeout: 10),
                      "Retry should reappear after a repeated failure, proving Retry " +
                      "re-ran the full open-recover-open sequence rather than hanging or " +
                      "silently succeeding")
    }

    // MARK: - Phase 14 wiring (REC-15, D-10, D-11, D-12)

    func test_checkForUpdate_isHiddenWithoutAppStoreID() throws {
        let app = launchWithForcedStoreFailure()
        XCTAssertTrue(app.buttons["Retry loading your data"].waitForExistence(timeout: 10))
        XCTAssertFalse(app.buttons["Check the App Store for an update"].exists,
                       "Without an App Store ID there is no update link")
    }

    func test_checkForUpdate_isVisibleWithAppStoreID() throws {
        let app = launchWithForcedStoreFailure(extra: ["-dp_uitest_app_store_id", "123456789"])
        XCTAssertTrue(app.buttons["Check the App Store for an update"].waitForExistence(timeout: 10))
    }

    func test_retryFailingAgain_showsStillCouldntOpen() throws {
        let app = launchWithForcedStoreFailure()
        let retry = app.buttons["Retry loading your data"]
        XCTAssertTrue(retry.waitForExistence(timeout: 10))
        retry.tap()
        XCTAssertTrue(app.staticTexts.containing(label: "Still couldn't open your data").firstMatch
                        .waitForExistence(timeout: 10),
                      "A failed manual retry shows the inline feedback")
    }

    func test_email_withoutMailApp_showsSupportAddressAndCopyAddress() throws {
        let app = launchWithForcedStoreFailure(extra: ["-dp_uitest_open_url", "discard"])
        let email = app.buttons["Email the developer with diagnostic details"]
        XCTAssertTrue(email.waitForExistence(timeout: 10))
        email.tap()
        XCTAssertTrue(app.staticTexts.containing(label: "support@example.invalid").firstMatch
                        .waitForExistence(timeout: 10),
                      "A refused mail hand-off shows the support address")
        XCTAssertTrue(app.buttons["Copy the support email address"].exists)
    }

    // MARK: - Helpers

    private func launchWithForcedStoreFailure(extra: [String] = []) -> XCUIApplication {
        let app = XCUIApplication.dpMake()
        app.launchArguments += [
            "-dp_uitest", "YES",
            "-dp_uitest_force_store_failure", "YES",
        ] + extra
        app.launch()
        return app
    }
}

extension XCUIElementQuery {
    /// Elements whose label contains `text` (app strings are English-only).
    func containing(label text: String) -> XCUIElementQuery {
        matching(NSPredicate(format: "label CONTAINS %@", text))
    }
}
