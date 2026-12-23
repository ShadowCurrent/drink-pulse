import XCTest

/// Plan 15-05: what the app shows after Delete All Data, from the new setup to the empty tabs.
extension DeleteAllDataUITests {

    /// The deleted profile was male. The second setup knows nothing of it, and the app it leads to
    /// holds no earlier drink.
    func test_secondOnboarding_startsFresh_andLeadsToAnEmptyToday() {
        launch()
        confirmDeleteAll(scrollToDeleteAll())
        assertOnboardingStarts()

        getStarted.tap()
        let next = app.buttons["Continue"]
        XCTAssertTrue(next.waitForExistence(timeout: 5))
        XCTAssertFalse(next.isEnabled, "No sex is chosen in advance")
        OnboardingWalk.chooseSex("Female", in: app)
        next.tap()
        next.tap()
        finishOnboarding()

        XCTAssertTrue(app.tabBars.buttons[UITestTabs.today].isSelected, "Setup ends on Today")
        let drinks = app.descendants(matching: .any)["today.tile.drinks"].firstMatch
        XCTAssertTrue(drinks.waitForExistence(timeout: 5))
        XCTAssertTrue("\(drinks.label) \(drinks.value ?? "")".contains("0"), "No drink today: \(drinks.label)")
        XCTAssertFalse(app.buttons["profile.setUp"].exists, "The new profile is there")
        openTab("History")
        XCTAssertTrue(app.staticTexts["No Drinks Yet"].waitForExistence(timeout: 10), "History is empty")
        XCTAssertFalse(eventRow(containing: "500 ml").exists, "The deleted drink stays away")
        openTab("Settings")
        let sex = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Sex'")).firstMatch
        for _ in 0..<8 where !(sex.exists && sex.isHittable) { app.swipeDown() }
        XCTAssertTrue(sex.label.contains("Female") || (sex.value as? String)?.contains("Female") == true, sex.label)
    }

    /// Leaving the app during the new setup must not lead to an app without a profile. The first
    /// two launches prove that the stored flag was set before.
    func test_relaunchAfterDeleteAll_showsOnboarding() {
        app = XCUIApplication.dpMake()
        app.launchArguments += ["-dp_uitest", "YES"]
        let stored = app.launchArguments
        app.launchArguments += ["-dp_force_onboarding", "YES"]
        app.launch()
        OnboardingWalk.walkToHealth(in: app)
        finishOnboarding()
        app.launchArguments = stored
        app.launch()
        XCTAssertTrue(app.tabBars.buttons[UITestTabs.today].waitForExistence(timeout: 15))
        XCTAssertFalse(getStarted.exists, "Setup was finished in the launch before")

        confirmDeleteAll(scrollToDeleteAll())
        assertOnboardingStarts()
        app.terminate()
        app.launch()

        XCTAssertTrue(getStarted.waitForExistence(timeout: 15), "The next launch starts with setup")
    }

    func test_deleteAll_removesARecoveredCopy() {
        launch(extraArguments: ["-dp_uitest_recovery", "readable"])
        XCTAssertTrue(recoveredCard.waitForExistence(timeout: 15), "Today shows the copy before the delete")
        confirmDeleteAll(scrollToDeleteAll())
        assertOnboardingStarts()
        OnboardingWalk.walkToHealth(in: app)
        finishOnboarding()

        XCTAssertFalse(recoveredCard.waitForExistence(timeout: 2), "No card on Today")
        openTab("Settings")
        for _ in 0..<8 { app.swipeDown() }
        XCTAssertTrue(app.staticTexts["Profile"].firstMatch.waitForExistence(timeout: 5), "The top of Settings")
        XCTAssertFalse(app.buttons["settings.recoveredData"].exists, "No row in Settings")
    }

    /// A pushed screen hides the tab bar, so only a tap on the weekly summary leads away from an
    /// open copy on Today. After the delete, that screen and the list under it have nothing to show.
    func test_deleteAll_closesTheOpenScreensOfTheCopies() {
        launch(extraArguments: ["-dp_uitest_recovery", "several", "-dp_uitest_warm_weekly_tap", "YES"])
        XCTAssertTrue(recoveredCard.waitForExistence(timeout: 15))
        recoveredCard.tap()
        let row = app.buttons.matching(identifier: "recovered.list.copy").firstMatch
        XCTAssertTrue(row.waitForExistence(timeout: 5))
        row.tap()
        XCTAssertTrue(app.buttons["recovered.restore"].waitForExistence(timeout: 5), "The screen of a copy is open")
        XCUIDevice.shared.press(.home)
        XCTAssertTrue(app.wait(for: .runningBackground, timeout: 10))
        app.activate()
        XCTAssertTrue(app.navigationBars["Insights"].waitForExistence(timeout: 10), "The tap leads to Insights")

        confirmDeleteAll(scrollToDeleteAll())
        assertOnboardingStarts()
        OnboardingWalk.walkToHealth(in: app)
        finishOnboarding()

        XCTAssertTrue(app.navigationBars[UITestTabs.today].waitForExistence(timeout: 5), "Today is back at its first screen")
        XCTAssertFalse(app.navigationBars["Recovered Data"].exists)
        XCTAssertFalse(recoveredCard.exists)
    }

    private var recoveredCard: XCUIElement { app.buttons["today.recoveredData"] }

    /// Taps Done on Apple Health and waits for the app under the cover.
    private func finishOnboarding() {
        let done = app.buttons["Done"]
        XCTAssertTrue(done.waitForExistence(timeout: 5))
        done.tap()
        XCTAssertTrue(app.tabBars.buttons[UITestTabs.today].waitForExistence(timeout: 10), "Setup leads into the app")
    }
}
