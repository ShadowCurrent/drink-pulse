import XCTest

/// One beer of 500 ml and 5 % (2.0 std) that is dated tomorrow: the phone is in Honolulu, the drink in Kiritimati,
/// exactly 24 hours ahead. The week starts on that day, so the beer is in the next week on any weekday.
/// A run across midnight in Honolulu (10:00 UTC) can fail.
@MainActor
final class InsightsNextPeriodUITests: XCTestCase {
    private var app: XCUIApplication!

    override func setUpWithError() throws {
        continueAfterFailure = false
    }

    func test_drinkDatedTomorrow_isInTheNextWeek_andTodayReturns() throws {
        try launchInHonolulu()
        let hero = app.descendants(matching: .any)["today.hero"]
        XCTAssertTrue(hero.waitForExistence(timeout: 10))
        XCTAssertTrue(hero.label.contains("0.0"), "Today should not count the beer, got '\(hero.label)'")

        let tab = app.dpTab("Insights")
        XCTAssertTrue(tab.waitForExistence(timeout: 10))
        tab.tap()
        XCTAssertTrue(app.staticTexts["This week"].waitForExistence(timeout: 10), "Insights opens on this week")
        XCTAssertTrue(app.staticTexts["0.0 std"].waitForExistence(timeout: 5), "This week has no drink")

        let next = app.buttons["insights.nav.next"]
        XCTAssertTrue(next.isEnabled, "The next week has a drink")
        next.tap()
        XCTAssertTrue(app.staticTexts["Next week"].waitForExistence(timeout: 5))
        XCTAssertTrue(app.staticTexts["2.0 std"].waitForExistence(timeout: 5), "The beer is in the next week")
        XCTAssertFalse(next.isEnabled, "Nothing lies after the next week")

        app.buttons["insights.nav.todayButton"].tap()
        XCTAssertTrue(app.staticTexts["This week"].waitForExistence(timeout: 5))
        XCTAssertTrue(app.staticTexts["0.0 std"].waitForExistence(timeout: 5))
    }

    /// The first weekday comes from the locale: `fw` is tomorrow in Honolulu.
    private func launchInHonolulu() throws {
        var honolulu = Calendar(identifier: .gregorian)
        honolulu.timeZone = try XCTUnwrap(TimeZone(identifier: "Pacific/Honolulu"))
        let tomorrow = try XCTUnwrap(honolulu.date(byAdding: .day, value: 1, to: .now))
        let names = ["sun", "mon", "tue", "wed", "thu", "fri", "sat"]
        let firstWeekday = names[honolulu.component(.weekday, from: tomorrow) - 1]

        app = XCUIApplication.dpMake(locale: UITestLocale(languages: "(en)", region: "en_US@fw=\(firstWeekday)"))
        app.launchEnvironment["TZ"] = "Pacific/Honolulu"
        app.launchArguments += [
            "-dp_onboarding_done", "YES",
            "-dp_uitest", "YES",
            "-dp_uitest_unit", "metric",
            "-dp_uitest_dataset", "tomorrow",
        ]
        app.launch()
    }
}
