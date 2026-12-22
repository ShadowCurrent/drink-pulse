import XCTest

/// Setup is done and there is no profile (15 D-16 to D-18): honest amounts in grams, no comparison
/// with a limit nobody chose, and one sheet that sets the profile up.
@MainActor
final class NoProfileUITests: XCTestCase {

    override func setUpWithError() throws {
        continueAfterFailure = false
    }

    private func launchWithoutProfile(extraArguments: [String] = []) -> XCUIApplication {
        let app = XCUIApplication.dpMake()
        app.launchArguments += extraArguments + [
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

    func test_noProfile_insightsShowsPrompt_inPlaceOfTheComparison() {
        let app = launchWithoutProfile()
        app.dpTab("Insights").tap()
        XCTAssertTrue(app.navigationBars["Insights"].waitForExistence(timeout: 10))
        XCTAssertTrue(app.staticTexts["19.7 g"].waitForExistence(timeout: 5), "The total is in grams, one decimal")
        XCTAssertEqual(labels(containing: "limit", in: app).matching(
            NSPredicate(format: "label BEGINSWITH 'Daily'")).count, 0, "No limit rule in the chart")

        let prompt = app.buttons["profile.setUp"].firstMatch
        for _ in 0..<5 where !prompt.isHittable { app.swipeUp() }
        XCTAssertTrue(prompt.isHittable, "The prompt stands where the comparison would be")
        XCTAssertFalse(app.staticTexts["Guideline Comparison"].exists)
        XCTAssertEqual(labels(containing: "WHO", in: app).count, 0, "No guideline is assumed")

        setUpProfile(in: app)

        XCTAssertTrue(app.staticTexts["Guideline Comparison"].waitForExistence(timeout: 5),
                      "The comparison replaces the prompt")
    }

    func test_noProfile_historyAndAddDrinkShowGrams() {
        let app = launchWithoutProfile()
        app.dpTab("History").tap()
        let row = app.buttons.matching(NSPredicate(format: "label CONTAINS '500 ml'")).firstMatch
        XCTAssertTrue(row.waitForExistence(timeout: 10))
        XCTAssertTrue(row.label.contains("19.7 g"), row.label)
        XCTAssertFalse(app.buttons["profile.setUp"].exists, "History has no prompt")

        app.dpTab(UITestTabs.today).tap()
        app.buttons["addDrink.button"].tap()
        let beer = app.buttons["addDrink.type.beer"]
        XCTAssertTrue(beer.waitForExistence(timeout: 10))
        beer.tap()
        // 500 ml at 5 %, the defaults of a beer.
        let pureAlcohol = labels(containing: "19.7 g", in: app).firstMatch
        XCTAssertTrue(app.navigationBars["Beer"].waitForExistence(timeout: 5))
        for _ in 0..<3 where !pureAlcohol.exists { app.swipeUp() }
        XCTAssertTrue(pureAlcohol.exists, "Pure Alcohol is in grams")
        XCTAssertFalse(app.navigationBars["Beer"].buttons["profile.setUp"].exists)
    }

    func test_noProfile_calendarAndEditDrinkShowGrams() {
        let app = launchWithoutProfile()
        app.dpTab("History").tap()
        let row = app.buttons.matching(NSPredicate(format: "label CONTAINS '500 ml'")).firstMatch
        XCTAssertTrue(row.waitForExistence(timeout: 10))

        app.segmentedControls.buttons["Calendar"].tap()
        XCTAssertTrue(app.collectionViews.firstMatch.waitForExistence(timeout: 5))
        for _ in 0..<3 where !row.isHittable { app.swipeUp() }
        XCTAssertGreaterThan(labels(containing: "19.7 g", in: app).count, 0, "The day of the calendar is in grams")
        XCTAssertEqual(labels(containing: " std", in: app).count, 0, "No standard drinks without a profile")

        row.tap()
        XCTAssertTrue(app.navigationBars["Edit Drink"].waitForExistence(timeout: 5))
        let pureAlcohol = labels(containing: "19.7 g", in: app).firstMatch
        // Drag from the Date label, below the wheels: a swipe on a wheel changes the volume.
        let start = app.staticTexts["Date"].coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5))
        start.press(forDuration: 0.05, thenDragTo: start.withOffset(CGVector(dx: 0, dy: -500)))
        XCTAssertTrue(pureAlcohol.waitForExistence(timeout: 5), "Pure Alcohol is in grams")
    }

    func test_noProfile_settingsShowsTheForm_andSetsUpTheProfile() {
        let app = launchWithoutProfile()
        app.dpTab("Settings").tap()
        XCTAssertTrue(app.navigationBars["Settings"].waitForExistence(timeout: 10))
        XCTAssertTrue(app.buttons["profile.setUp"].waitForExistence(timeout: 5), "Settings shows the profile row")
        XCTAssertEqual(app.activityIndicators.count, 0, "No endless spinner")
        XCTAssertTrue(settingsRow("Appearance", in: app).exists)
        XCTAssertFalse(settingsRow("Volume Unit", in: app).exists, "Other preferences live in the profile")

        setUpProfile(in: app)

        let sex = settingsRow("Sex", in: app)
        XCTAssertTrue(sex.waitForExistence(timeout: 5), "The profile rows replace the prompt")
        XCTAssertTrue(sex.label.contains("Female") || (sex.value as? String)?.contains("Female") == true, sex.label)
        XCTAssertTrue(settingsRow("Volume Unit", in: app).exists)
        XCTAssertFalse(app.buttons["profile.setUp"].exists)
    }

    func test_noProfile_settingsKeepsTheDataActions() {
        let app = launchWithoutProfile()
        app.dpTab("Settings").tap()
        XCTAssertTrue(app.buttons["profile.setUp"].waitForExistence(timeout: 10))
        for title in ["Export All Data", "Delete All Data"] {
            let row = app.buttons[title]
            for _ in 0..<5 where !row.isHittable { app.swipeUp() }
            XCTAssertTrue(row.isHittable, "\(title) works without a profile")
        }
    }

    // MARK: - Accessibility

    func test_noProfile_accessibilityAudit() throws {
        try auditTodayAndSheet(variant: "standard")
    }

    func test_noProfile_accessibilityAudit_dark() throws {
        try auditTodayAndSheet(variant: "dark", appearance: .dark)
    }

    func test_noProfile_accessibilityAudit_ax5() throws {
        try auditTodayAndSheet(variant: "ax5", contentSizeCategory: AuditLaunch.ax5Category)
    }

    /// Audits Today with the prompt on screen, then the sheet as it opens, with every audit type.
    private func auditTodayAndSheet(
        variant: String, appearance: XCUIDevice.Appearance = .light, contentSizeCategory: String? = nil
    ) throws {
        pinAppearance(appearance)
        var arguments = ["-dp_color_scheme", "system"]
        if let contentSizeCategory {
            arguments += ["-UIPreferredContentSizeCategoryName", contentSizeCategory]
        }
        let app = launchWithoutProfile(extraArguments: arguments)
        let setUp = app.buttons["profile.setUp"]
        for _ in 0..<6 where !(setUp.exists && setUp.isHittable) { app.dpScroll(by: 300) }
        XCTAssertTrue(setUp.isHittable, "The prompt should be on screen for the audit")
        // Report every issue of a pass, not only the first one.
        continueAfterFailure = true
        let auditToday = {
            try self.assertNoAuditIssues(
                in: app, types: .all, screen: "Today without a profile", variant: variant,
                exemptElementKeys: contentSizeCategory == nil ? [] : AuditBarControls.keys,
                ignoreTabBarOccludedContent: true,
                ignoreTabBarElementlessContrast: true, // D11-31; D13-02 known gap on Today, also with a profile
                exemptSystemControl: Self.borderedAccentLabel
            )
        }
        if contentSizeCategory == nil {
            // Not decided by the owner yet, so a visible expected failure and not an exemption: the
            // title "Alcohol-Free ..." of `MetricTile`. The finding also appears with a profile once
            // the tiles are in view. Strict: remove this when the finding is gone.
            try XCTExpectFailure(
                "MetricTile title reports textClipped (15-02 deferred item)", strict: true,
                failingBlock: auditToday,
                issueMatcher: { $0.compactDescription.contains("type=textClipped element=none#type=nil") }
            )
        } else {
            try auditToday()
        }

        setUp.tap()
        guard app.buttons["profileSetup.confirm"].waitForExistence(timeout: 5) else {
            return XCTFail("The profile sheet should open")
        }
        try assertNoAuditIssues(in: app, types: .all, screen: "Profile sheet", variant: variant)
    }

    /// 15-UI-SPEC "Bordered buttons, to measure": the accent label on the system fill can miss 4.5:1.
    /// The phase keeps the app accent and reports the value to the owner, so it is recorded here.
    private static func borderedAccentLabel(_ issue: XCUIAccessibilityAuditIssue) -> String? {
        guard issue.auditType == .contrast, issue.element?.identifier == "profile.setUp" else { return nil }
        return "15-UI-SPEC accent label of the bordered Set Up Profile button"
    }

    private func settingsRow(_ title: String, in app: XCUIApplication) -> XCUIElement {
        app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", title)).firstMatch
    }
}
