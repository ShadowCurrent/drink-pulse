import XCTest

/// The phone changes its time zone: `TZ` sets the zone at launch, and `-dp_uitest_switch_zone` switches it when the
/// app comes back from the background. The seeded log is one beer of 500 ml and 5 % at launch (2.0 std). It has no
/// stored zone, so its day and time follow the phone and show which zone a screen uses. `HistoryTimeZoneUITests` covers
/// a drink that keeps its own zone.
///
/// Honolulu (UTC-10) and Kiritimati (UTC+14) have no daylight saving time, so they always show the same clock time on
/// two neighbouring days.
@MainActor
final class TimeZoneChangeUITests: XCTestCase {
    private static let honolulu = "Pacific/Honolulu"
    private static let kiritimati = "Pacific/Kiritimati"
    private var app: XCUIApplication!

    override func setUpWithError() throws {
        continueAfterFailure = false
    }

    /// Proves the mechanism that the other tests use.
    func test_tzEnvironment_setsTheZoneOfTheApp() throws {
        for zone in [Self.honolulu, Self.kiritimati] {
            let before = Date.now
            launch(zone: zone)
            let after = Date.now
            openTab("History")
            let row = app.buttons.matching(NSPredicate(format: "label CONTAINS '500 ml'")).firstMatch
            XCTAssertTrue(row.waitForExistence(timeout: 10), "History should list the beer")
            row.tap()
            let picker = app.datePickers.firstMatch
            for _ in 0..<5 where !picker.exists { app.swipeUp() }
            XCTAssertTrue(picker.waitForExistence(timeout: 5), "Edit Drink should show the date")
            let expected = [before, after].map { text($0, .dateTime.month(.abbreviated).day().year(), in: zone) }
            let shown = picker.debugDescription
            XCTAssertTrue(expected.contains { shown.contains($0) }, "\(zone): expected \(expected), got \(shown)")
            app.terminate()
        }
    }

    /// Midnight is another instant in the new zone, so the amounts per day have to be sorted again.
    func test_insightsAllTime_keepsItsTotal() throws {
        launch(zone: "Europe/Istanbul", switchingTo: "Europe/Warsaw")
        openInsightsAllTime()
        XCTAssertTrue(app.staticTexts["2.0 std"].waitForExistence(timeout: 5), "The seeded beer is 2.0 std")
        leaveAndReturn()
        XCTAssertTrue(app.segmentedControls.firstMatch.waitForExistence(timeout: 5))
        XCTAssertFalse(app.staticTexts["0.0 std"].waitForExistence(timeout: 2), "The total must not be lost")
        XCTAssertTrue(app.staticTexts["2.0 std"].exists, "The total should stay")
    }

    /// The dates of All Time come from the calendar of the screen.
    func test_insightsAllTime_showsTheDayOfTheNewZone() throws {
        let before = Date.now
        launch(zone: Self.kiritimati, switchingTo: Self.honolulu)
        openInsightsAllTime()
        let card = app.buttons["insights.yourDrinks"]
        for _ in 0..<5 where !(card.exists && card.isHittable) { app.swipeUp() }
        card.tap()
        let style = Date.FormatStyle.dateTime.month(.abbreviated).day().year()
        let heading = app.descendants(matching: .any)["yourDrinks.heading"]
        assertLabel(of: heading, shows: style, in: Self.kiritimati, since: before)
        leaveAndReturn()
        assertLabel(of: heading, shows: style, in: Self.honolulu, since: before)
    }

    /// The beer moves to the bar of the day before. The order of the bars matters: their names are formatted in the zone
    /// of the phone, so a week of the old zone would show the right name in the wrong place, after a Saturday.
    func test_today_showsTheWeekOfTheNewZone() throws {
        let start = Date.now
        launch(zone: Self.kiritimati, switchingTo: Self.honolulu)
        assertWeek(in: Self.kiritimati, beerAt: start)
        leaveAndReturn()
        assertWeek(in: Self.honolulu, beerAt: start)
    }

    func test_historyCalendar_staysOnToday() throws {
        let before = Date.now
        launch(zone: "Europe/Istanbul", switchingTo: "Europe/Warsaw")
        openTab("History")
        app.historySegmentButton("Calendar").tap()
        let header = app.descendants(matching: .any).matching(identifier: "history.dayHeader").firstMatch
        XCTAssertTrue(header.waitForExistence(timeout: 10))
        XCTAssertTrue(header.label.hasPrefix("Today"), "The calendar opens on today, got '\(header.label)'")
        let row = app.buttons.matching(NSPredicate(format: "label CONTAINS '500 ml'")).firstMatch
        let time = Date.FormatStyle.dateTime.hour().minute()
        assertLabel(of: row, shows: time, in: "Europe/Istanbul", since: before)

        leaveAndReturn()
        XCTAssertFalse(app.buttons["history.calendar.today"].firstMatch.waitForExistence(timeout: 2),
                       "The calendar is still on today, got '\(header.label)'")
        XCTAssertTrue(header.label.hasPrefix("Today"), "Today should stay selected, got '\(header.label)'")
        assertLabel(of: row, shows: time, in: "Europe/Warsaw", since: before)
    }

    // MARK: - Helpers

    private func openInsightsAllTime() {
        openTab("Insights")
        let periods = app.segmentedControls.firstMatch
        XCTAssertTrue(periods.waitForExistence(timeout: 10))
        periods.buttons["All"].tap()
    }

    /// The hook switches the zone when the app is active again.
    private func leaveAndReturn() {
        XCUIDevice.shared.press(.home)
        XCTAssertTrue(app.wait(for: .runningBackground, timeout: 10), "The app should go to the background")
        app.activate()
    }

    /// This Week starts on Sunday (English US) and has the seeded beer in the bar of its weekday in `zone`.
    private func assertWeek(in zone: String, beerAt date: Date, line: UInt = #line) {
        let weekday = text(date, .dateTime.weekday(.wide), in: zone)
        let beer = app.descendants(matching: .any)
            .matching(NSPredicate(format: "label == %@ AND value == '2.0 std'", weekday)).firstMatch
        XCTAssertTrue(beer.waitForExistence(timeout: 10), "\(zone): the beer should be on \(weekday)", line: line)
        let days = ["Sunday", "Monday", "Tuesday", "Wednesday", "Thursday", "Friday", "Saturday"]
        let shown = days.sorted { bar($0).frame.minX < bar($1).frame.minX }
        XCTAssertEqual(shown, days, "\(zone): the order of the bars", line: line)
    }

    private func bar(_ weekday: String) -> XCUIElement {
        app.descendants(matching: .any).matching(NSPredicate(format: "label == %@", weekday)).firstMatch
    }

    /// Minutes can pass between the launch and the check, so every minute since `start` is accepted.
    private func assertLabel(of element: XCUIElement, shows style: Date.FormatStyle, in zone: String,
                             since start: Date, line: UInt = #line) {
        let expected = Set(stride(from: start, through: .now + 60, by: 60).map { text($0, style, in: zone) })
        let matches = NSCompoundPredicate(orPredicateWithSubpredicates: expected.map {
            NSPredicate(format: "label CONTAINS %@", $0)
        })
        let shown = expectation(for: matches, evaluatedWith: element)
        XCTAssertEqual(XCTWaiter().wait(for: [shown], timeout: 10), .completed,
                       "\(zone): expected \(expected), got '\(element.exists ? element.label : "nothing")'", line: line)
    }

    private func launch(zone: String, switchingTo newZone: String? = nil) {
        app = XCUIApplication.dpMake()
        app.launchEnvironment["TZ"] = zone
        app.launchArguments += [
            "-dp_onboarding_done", "YES",
            "-dp_uitest", "YES",
            "-dp_uitest_unit", "metric",
            "-dp_uitest_dataset", "nozone",
        ]
        if let newZone { app.launchArguments += ["-dp_uitest_switch_zone", newZone] }
        app.launch()
    }

    private func openTab(_ title: String) {
        let tab = app.dpTab(title)
        XCTAssertTrue(tab.waitForExistence(timeout: 10), "The \(title) tab should be visible")
        tab.tap()
    }

    /// `date` as the app shows it (English US) in `zone`.
    private func text(_ date: Date, _ style: Date.FormatStyle, in zone: String) -> String {
        var style = style.locale(Locale(identifier: UITestLocale.english.region))
        style.timeZone = TimeZone(identifier: zone)!
        return date.formatted(style)
    }
}
