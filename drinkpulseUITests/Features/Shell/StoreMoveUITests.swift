import XCTest

/// The move of the store into the App Group as the user sees it: launches over real files in folders of the
/// test, through the real placement (`-dp_uitest_store_move`, plan 0059).
@MainActor
final class StoreMoveUITests: XCTestCase {
    private static let names = ["Made-up Lager", "Made-up Stout", "Made-up Cider"]
    private var app: XCUIApplication!

    override func setUpWithError() throws {
        continueAfterFailure = false
    }

    func testFirstLaunchAfterTheUpdateShowsTheWholeHistory() throws {
        launch("seed")
        assertTodayWithoutQuestions()
        openTab("History")
        assertDrinks(Self.names)
        assertStoreStatus(["App Group", "moved", "equal", "still there"])
    }

    func testADrinkLoggedAfterTheMoveIsThereAfterARestart() throws {
        launch("seed")
        logBeer(named: "Made-up Fourth")
        openTab("History")
        assertDrinks(Self.names + ["Made-up Fourth"])

        // As a user ends an app: first away from the screen, which is when SwiftData saves.
        XCUIDevice.shared.press(.home)
        XCTAssertTrue(app.wait(for: .runningBackground, timeout: 5) || app.state == .runningBackgroundSuspended)
        sleep(3)
        app.terminate()
        launch("keep")
        assertTodayWithoutQuestions()
        openTab("History")
        assertDrinks(Self.names + ["Made-up Fourth"])
    }

    /// The check waits 20 seconds. Only a real iPhone can be locked, so here it must not write.
    func testLockedCheckOnAnUnlockedPhoneSavesNothing() throws {
        launch("seed")
        openTab("Settings")
        let check = app.buttons["dp_dev_check_locked"]
        for _ in 0..<12 where !(check.exists && check.isHittable) { app.collectionViews.firstMatch.swipeUp() }
        check.tap()
        let text = "not locked, 3 drinks, nothing saved"
        let result = app.descendants(matching: .any)
            .matching(NSPredicate(format: "label CONTAINS %@ OR value CONTAINS %@", text, text)).firstMatch
        XCTAssertTrue(result.waitForExistence(timeout: 40), "The check should say that it saved nothing")
    }

    func testBusyHistoryShowsTryAgain() throws {
        launch("busy")
        XCTAssertTrue(app.staticTexts["Your history is in use"].waitForExistence(timeout: 15))
        XCTAssertTrue(app.staticTexts["A widget is reading it. Try again in a moment."].exists)
        XCTAssertFalse(app.tabBars.firstMatch.exists, "The app stays closed while the widget reads")
        app.buttons["Retry loading your data"].tap()

        assertTodayWithoutQuestions()
        openTab("History")
        assertDrinks(Self.names)
    }

    /// The old store is a second copy of the history. After the delete nothing may bring a drink back.
    func testDeletedDrinksStayAwayAfterARestart() throws {
        launch("seed")
        openTab("Settings")
        let delete = app.buttons["Delete Data…"]
        for _ in 0..<8 where !(delete.exists && delete.isHittable) { app.collectionViews.firstMatch.swipeUp() }
        delete.tap()
        let drinksOnly = app.buttons["Delete Drinks Only"].firstMatch
        XCTAssertTrue(drinksOnly.waitForExistence(timeout: 5))
        drinksOnly.tap()
        XCTAssertTrue(drinksOnly.waitForNonExistence(timeout: 5))
        let complete = app.alerts["Drinks Deleted"]
        XCTAssertTrue(complete.waitForExistence(timeout: 10), "No copy remains")
        complete.buttons.firstMatch.tap()
        assertStoreStatus(["App Group", "gone"])

        app.terminate()
        launch("keep")
        assertTodayWithoutQuestions()
        openTab("History")
        XCTAssertFalse(row("Made-up").waitForExistence(timeout: 3))
    }

    // MARK: - Helpers

    private func launch(_ mode: String) {
        app = XCUIApplication.dpMake()
        app.launchArguments += [
            "-dp_uitest", "YES", "-dp_onboarding_done", "YES", "-dp_uitest_store_move", mode,
        ]
        app.launch()
    }

    private func openTab(_ name: String) {
        let tab = app.dpTab(name)
        XCTAssertTrue(tab.waitForExistence(timeout: 15), "\(name) tab should exist")
        tab.tap()
        XCTAssertTrue(app.navigationBars[name].waitForExistence(timeout: 5))
    }

    private func assertTodayWithoutQuestions() {
        XCTAssertTrue(app.navigationBars["Today"].waitForExistence(timeout: 15))
        XCTAssertFalse(app.buttons["Get Started"].exists, "No onboarding")
        XCTAssertEqual(app.alerts.count + app.sheets.count, 0, "No question and no error")
        XCTAssertFalse(app.buttons["today.recoveredData"].waitForExistence(timeout: 2), "No recovered copy")
    }

    private func row(_ name: String) -> XCUIElement {
        app.buttons.matching(NSPredicate(format: "label CONTAINS %@", name)).firstMatch
    }

    private func assertDrinks(_ names: [String]) {
        for name in names {
            XCTAssertTrue(row(name).waitForExistence(timeout: 10), "\(name) should be in History")
        }
        XCTAssertEqual(app.buttons.matching(NSPredicate(format: "label CONTAINS 'Made-up'")).count, names.count)
    }

    private func logBeer(named name: String) {
        openTab("Today")
        app.buttons["Add Drink"].tap()
        let beer = app.buttons["Beer"]
        XCTAssertTrue(beer.waitForExistence(timeout: 10))
        beer.tap()
        let field = app.textFields["Custom Name"]
        XCTAssertTrue(field.waitForExistence(timeout: 5))
        field.tap()
        field.typeText(name)
        app.buttons["drinkForm.confirm"].tap()
        XCTAssertTrue(app.navigationBars["Add Drink"].waitForNonExistence(timeout: 5))
    }

    /// The Developer part of Settings, which reads the files themselves.
    private func assertStoreStatus(_ values: [String]) {
        openTab("Settings")
        let refresh = app.buttons["dp_dev_refresh_store_status"]
        for _ in 0..<12 where !(refresh.exists && refresh.isHittable) { app.collectionViews.firstMatch.swipeUp() }
        refresh.tap()
        // The rows are above the button, the first one last.
        for text in values.reversed() {
            let row = app.descendants(matching: .any)
                .matching(NSPredicate(format: "label CONTAINS %@ OR value CONTAINS %@", text, text)).firstMatch
            for _ in 0..<4 where !row.exists { app.collectionViews.firstMatch.swipeDown(velocity: .slow) }
            XCTAssertTrue(row.exists, "The store status should say \(text)")
        }
    }
}
