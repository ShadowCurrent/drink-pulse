import XCTest

/// Delete Drinks Only keeps the profile and the user in Settings, and Cancel keeps everything.
extension DeleteAllDataUITests {

    func test_drinksOnly_staysInSettings_withTheProfile_andAnEmptyHistory() {
        launch()
        assertSeededEventExists()
        confirmDelete(scrollToDeleteAll(), .drinks)
        acceptSuccess()

        assertStaysInSettings()
        assertProfileIsKept()
        openTab("History")
        XCTAssertTrue(app.staticTexts["No Drinks Yet"].waitForExistence(timeout: 10), "History is empty")
        XCTAssertFalse(eventRow(containing: "500 ml").exists)
        openTab(UITestTabs.today)
        XCTAssertTrue(app.navigationBars[UITestTabs.today].waitForExistence(timeout: 5))
        XCTAssertFalse(app.buttons["profile.setUp"].exists, "Today still knows the profile")
    }

    /// The alert that confirms the delete stays too, and its OK uncovers the app.
    func test_drinksOnly_withTheLargestText_confirmsTheDelete() {
        launch(extraArguments: ["-UIPreferredContentSizeCategoryName", AuditLaunch.ax5Category])
        confirmDelete(scrollToDeleteAll(), .drinks)
        acceptSuccess()
        assertStaysInSettings()
    }

    /// OK has to uncover the app, and the second run removes the rest.
    func test_drinksOnly_copiesFailure_saysWhatRemains_andASecondDeleteFinishes() {
        launch(failure: "copies")
        confirmDelete(scrollToDeleteAll(), .drinks)
        let alert = app.alerts["Some Copies Remain"]
        XCTAssertTrue(alert.waitForExistence(timeout: 10))
        XCTAssertEqual(app.alerts.count, 1)
        alert.buttons["OK"].tap()
        XCTAssertTrue(alert.waitForNonExistence(timeout: 5))
        assertStaysInSettings()

        confirmDelete(scrollToDeleteAll(), .drinks)
        acceptSuccess()
        XCTAssertFalse(alert.exists, "Nothing remains after the second delete")
        assertStaysInSettings()
        assertProfileIsKept()
    }

    /// The other tests set the flag by a launch argument, which hides the stored one. Here a real
    /// setup stores it.
    func test_drinksOnly_relaunch_staysInTheApp() {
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

        confirmDelete(scrollToDeleteAll(), .drinks)
        acceptSuccess()
        assertStaysInSettings()
        app.terminate()
        app.launch()

        XCTAssertTrue(app.tabBars.buttons[UITestTabs.today].waitForExistence(timeout: 15))
        XCTAssertFalse(getStarted.waitForExistence(timeout: 2), "Setup does not start again")
    }

    func test_drinksOnly_removesARecoveredCopy() {
        launch(extraArguments: ["-dp_uitest_recovery", "readable"])
        XCTAssertTrue(recoveredCard.waitForExistence(timeout: 15), "Today shows the copy before the delete")
        confirmDelete(scrollToDeleteAll(), .drinks)
        acceptSuccess()
        assertStaysInSettings()

        openTab(UITestTabs.today)
        XCTAssertTrue(app.navigationBars[UITestTabs.today].waitForExistence(timeout: 5))
        XCTAssertFalse(recoveredCard.waitForExistence(timeout: 2), "Nothing offers the deleted drinks again")
    }

    /// The tabs stay alive, so an old month in the calendar would hide the next drink.
    func test_drinksOnly_returnsTheCalendarToToday() {
        launch(extraArguments: ["-dp_uitest_dataset", "outsidewindow"])
        openTab("History")
        app.historySegmentButton("Calendar").tap()
        XCTAssertTrue(app.historyCalendar.waitForExistence(timeout: 5))
        let today = app.buttons["history.calendar.today"].firstMatch
        XCTAssertFalse(today.exists, "The calendar opens on today")
        let grid = app.historyCalendar.collectionViews.firstMatch
        grid.swipeRight()
        XCTAssertTrue(today.waitForExistence(timeout: 5), "The calendar shows an earlier month")
        // The middle of the grid is a day in every month.
        grid.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5)).tap()
        XCTAssertTrue(app.staticTexts["Today"].waitForNonExistence(timeout: 5), "An earlier day is selected")

        confirmDelete(scrollToDeleteAll(), .drinks)
        acceptSuccess()
        assertStaysInSettings()

        openTab("History")
        XCTAssertTrue(app.historyCalendar.waitForExistence(timeout: 5))
        XCTAssertFalse(today.waitForExistence(timeout: 2), "The calendar is back on today")
        XCTAssertTrue(app.historyCalendar.isHittable)
    }

    /// Nothing can be restored after a delete, so the question is an alert with a visible Cancel
    /// button below both options.
    func test_cancel_deletesNothing() {
        launch()
        scrollToDeleteAll().tap()
        let question = app.alerts["Delete Data?"]
        XCTAssertTrue(question.waitForExistence(timeout: 5), "The question is an alert")
        let cancel = question.buttons["Cancel"]
        XCTAssertTrue(cancel.isHittable)
        XCTAssertGreaterThanOrEqual(cancel.frame.minY, option(.drinks).frame.maxY)
        XCTAssertGreaterThanOrEqual(cancel.frame.minY, option(.everything).frame.maxY)
        cancel.tap()
        XCTAssertTrue(question.waitForNonExistence(timeout: 5), "Cancel closes the question")

        assertStaysInSettings()
        assertProfileIsKept()
        assertSeededEventExists()
    }

    // MARK: - Helpers

    /// The one alert after a complete delete of the drinks.
    private func acceptSuccess() {
        let success = app.alerts["Drinks Deleted"]
        XCTAssertTrue(success.waitForExistence(timeout: 10), "The app confirms the delete")
        XCTAssertEqual(app.alerts.count, 1)
        XCTAssertTrue(success.staticTexts["Your profile and settings have not changed."].exists)
        success.buttons["OK"].tap()
        XCTAssertTrue(success.waitForNonExistence(timeout: 5))
    }

    private func assertStaysInSettings() {
        let cover = app.descendants(matching: .any)["deleteAll.progress"].firstMatch
        XCTAssertTrue(cover.waitForNonExistence(timeout: 10), "The app is not covered any more")
        XCTAssertFalse(getStarted.waitForExistence(timeout: 2), "Setup does not start")
        XCTAssertEqual(app.alerts.count, 0)
        XCTAssertTrue(app.navigationBars["Settings"].isHittable, "The user is still in Settings")
    }

    /// The seeded profile is male.
    private func assertProfileIsKept() {
        let sex = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Sex'")).firstMatch
        for _ in 0..<8 where !(sex.exists && sex.isHittable) { app.swipeDown() }
        XCTAssertTrue(sex.exists, "The profile rows are there")
        XCTAssertTrue(sex.label.contains("Male") || (sex.value as? String)?.contains("Male") == true, sex.label)
    }
}
