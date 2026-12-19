import XCTest

/// Wiring only: each forced failure class shows its own title and the D-09 controls.
@MainActor
final class StartupErrorVariantsUITests: XCTestCase {

    private enum Label {
        static let retry = "Retry loading your data"
        static let share = "Share diagnostic details for troubleshooting"
        static let email = "Email the developer with diagnostic details"
        static let saveCopy = "Save a copy of your data file to Files"
    }

    override func setUpWithError() throws {
        continueAfterFailure = false
    }

    func test_cannotOpen_showsTitleEmailAndShare_noSaveCopy() throws {
        let app = launch("cannotopen")
        XCTAssertTrue(app.staticTexts["This version can't open your data"].waitForExistence(timeout: 10))
        XCTAssertTrue(app.buttons[Label.email].exists)
        XCTAssertTrue(app.buttons[Label.share].exists)
        XCTAssertFalse(app.buttons[Label.saveCopy].exists)
    }

    func test_migrationFailed_hasNoRetry() throws {
        let app = launch("migrationfailed")
        XCTAssertTrue(app.staticTexts["This version can't open your data"].waitForExistence(timeout: 10))
        XCTAssertFalse(app.buttons[Label.retry].exists, "A failed migration offers no manual Retry")
    }

    func test_corrupt_showsSaveCopyEmailShareAndRetry() throws {
        let app = launch("corrupt")
        XCTAssertTrue(app.staticTexts["Your data file is damaged"].waitForExistence(timeout: 10))
        XCTAssertTrue(app.buttons[Label.saveCopy].exists)
        XCTAssertTrue(app.buttons[Label.email].exists)
        XCTAssertTrue(app.buttons[Label.share].exists)
        XCTAssertTrue(app.buttons[Label.retry].exists)
    }

    /// Review WR-01: the source file cannot be read, so the system exporter reports a failure.
    func test_corrupt_failedSaveCopy_showsThatNothingWasSaved() throws {
        let app = launch("corruptunreadable")
        let saveCopy = app.buttons[Label.saveCopy]
        XCTAssertTrue(saveCopy.waitForExistence(timeout: 10))
        saveCopy.tap()
        XCTAssertTrue(app.staticTexts["The copy wasn't saved. Your data file is unchanged."]
                        .waitForExistence(timeout: 15),
                      "A failed export must be reported on the screen")
    }

    func test_lowSpace_showsRetryAndShare_noEmail() throws {
        let app = launch("lowspace")
        XCTAssertTrue(app.staticTexts["Not enough storage"].waitForExistence(timeout: 10))
        XCTAssertTrue(app.buttons[Label.retry].exists)
        XCTAssertTrue(app.buttons[Label.share].exists)
        XCTAssertFalse(app.buttons[Label.email].exists)
    }

    func test_locked_showsUnlockTitleAndRetry() throws {
        let app = launch("locked")
        XCTAssertTrue(app.staticTexts["Unlock your iPhone"].waitForExistence(timeout: 10))
        XCTAssertTrue(app.buttons[Label.retry].exists)
    }

    private func launch(_ variant: String) -> XCUIApplication {
        let app = XCUIApplication.dpMake()
        app.launchArguments += [
            "-dp_uitest", "YES",
            "-dp_uitest_force_store_failure", variant,
        ]
        app.launch()
        return app
    }
}
