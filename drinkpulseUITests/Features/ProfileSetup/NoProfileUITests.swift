import XCTest

/// Setup is done and there is no profile (15 D-16 to D-18): honest amounts in grams, no comparison
/// with a limit nobody chose, and one sheet that sets the profile up.
@MainActor
final class NoProfileUITests: XCTestCase {

    override func setUpWithError() throws {
        continueAfterFailure = false
    }

    private func launchWithoutProfile() -> XCUIApplication {
        let app = XCUIApplication.dpMake()
        app.launchArguments += [
            "-dp_uitest", "YES",
            "-dp_onboarding_done", "YES",
            "-dp_uitest_no_profile", "YES",
        ]
        app.launch()
        XCTAssertTrue(app.navigationBars[UITestTabs.today].waitForExistence(timeout: 15), "Today should be shown")
        return app
    }

    /// Opens the sheet from the visible prompt, checks that confirm waits for a sex, and saves.
    private func setUpProfile(in app: XCUIApplication) {
        app.buttons["profile.setUp"].tap()
        let confirm = app.buttons["profileSetup.confirm"]
        XCTAssertTrue(confirm.waitForExistence(timeout: 5), "The profile sheet should open")
        XCTAssertFalse(confirm.isEnabled, "Confirm waits for a sex")
        OnboardingWalk.chooseSex("Female", in: app)
        XCTAssertTrue(confirm.isEnabled, "A sex is all the sheet needs")
        confirm.tap()
        XCTAssertTrue(confirm.waitForNonExistence(timeout: 5), "Saving closes the sheet")
    }

    private func labels(containing text: String, in app: XCUIApplication) -> XCUIElementQuery {
        app.descendants(matching: .any).matching(NSPredicate(format: "label CONTAINS %@", text))
    }

    func test_noProfile_todayShowsPrompt_andSheetBringsLimits() {
        let app = launchWithoutProfile()
        XCTAssertTrue(app.buttons["profile.setUp"].waitForExistence(timeout: 5), "Today shows the profile prompt")
        let hero = app.descendants(matching: .any)["today.hero"].firstMatch
        XCTAssertEqual(hero.label, "Pure alcohol today, 19.7 g")
        XCTAssertEqual(labels(containing: "WHO", in: app).count, 0, "No guideline is assumed")
        XCTAssertEqual(labels(containing: "%", in: app).count, 0, "No percent without a limit")
        XCTAssertFalse(app.staticTexts["Guideline Limits"].exists)

        setUpProfile(in: app)

        XCTAssertTrue(app.staticTexts["Guideline Limits"].waitForExistence(timeout: 5), "The limits card replaces the prompt")
        XCTAssertFalse(app.buttons["profile.setUp"].exists)
        // WHO female: one 500 ml beer is 2.0 standard drinks, twice the daily limit.
        XCTAssertTrue(hero.label.hasPrefix("Standard drinks today, 2.0"), hero.label)
        XCTAssertTrue(hero.label.contains("Over"), hero.label)
    }
}
