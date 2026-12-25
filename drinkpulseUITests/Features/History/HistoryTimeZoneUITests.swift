import XCTest

/// A drink from another zone in History. Honolulu (UTC-10) and Kiritimati (UTC+14) are exactly 24 hours apart, so a
/// drink logged now in Kiritimati is dated tomorrow on a phone in Honolulu, at any hour.
/// A run across midnight in Honolulu (10:00 UTC) can fail.
@MainActor
final class HistoryTimeZoneUITests: XCTestCase {
    private static let honolulu = "Pacific/Honolulu"
    private static let kiritimati = "Pacific/Kiritimati"
    private var app: XCUIApplication!

    override func setUpWithError() throws {
        continueAfterFailure = false
    }

    func test_list_showsTheDrinkUnderTomorrowsDate_andLogAgainUnderToday() throws {
        launchWithADrinkDatedTomorrow()
        openHistory()
        assertHeaders([dayTitle(of: .now, in: Self.kiritimati)])

        rows.firstMatch.press(forDuration: 1.2)
        let logAgain = app.buttons["Log Again"]
        XCTAssertTrue(logAgain.waitForExistence(timeout: 5))
        logAgain.tap()
        assertHeaders([dayTitle(of: .now, in: Self.kiritimati), "Today"])
        XCTAssertEqual(rows.count, 2)
    }

    func test_calendar_opensOnToday_andReachesTomorrow() throws {
        launchWithADrinkDatedTomorrow()
        openCalendar()
        assertHeaders(["Today"])
        XCTAssertTrue(app.staticTexts[Self.noDrinks].exists, "Today has no drink")

        selectTomorrow()
        assertHeaders([dayTitle(of: .now, in: Self.kiritimati)])
        XCTAssertEqual(rows.count, 1, "The beer is on tomorrow's date")

        // The last drink goes, and its day is on screen.
        openEditOfTheShownDrink()
        assertPickerShowsTomorrow()
        deleteInEdit()
        assertHeaders(["Today"])
        XCTAssertTrue(app.staticTexts[Self.noDrinks].waitForExistence(timeout: 5))
        XCTAssertEqual(app.state, .runningForeground)
    }

    /// History is not empty after the delete, so only the shorter range brings the calendar back to today.
    func test_calendar_returnsToToday_whenTheDrinkDatedTomorrowIsDeleted() throws {
        launchWithADrinkDatedTomorrow()
        openCalendar()
        selectTomorrow()
        openEditOfTheShownDrink()
        let logAgain = app.buttons["editDrink.logAgain"]
        scroll(to: logAgain)
        logAgain.tap()
        XCTAssertTrue(app.navigationBars["Edit Drink"].waitForNonExistence(timeout: 5))
        assertHeaders([dayTitle(of: .now, in: Self.kiritimati)])

        openEditOfTheShownDrink()
        deleteInEdit()
        assertHeaders(["Today"])
        XCTAssertTrue(rows.firstMatch.waitForExistence(timeout: 5), "The beer logged again is on today")
        XCTAssertTrue(app.buttons["history.calendar.today"].waitForNonExistence(timeout: 5))
        XCTAssertEqual(app.state, .runningForeground)
    }

    /// Saving never moves the drink, neither with another field changed nor with a new time.
    func test_editAndSave_keepTheDay_andTheZoneOfTheTime() throws {
        // The time goes to minute 00 below, which is a change only after the first minute of an hour.
        while calendar(Self.kiritimati).component(.minute, from: .now) == 0 { sleep(1) }
        launchWithADrinkDatedTomorrow()
        openHistory()
        let day = dayTitle(of: .now, in: Self.kiritimati)
        assertHeaders([day])
        let time = try XCTUnwrap(rows.firstMatch.label.components(separatedBy: "logged at ").last)

        openEditOfTheShownDrink()
        let name = app.textFields["Custom Name"]
        XCTAssertTrue(name.waitForExistence(timeout: 5))
        name.tap()
        name.typeText("Island Beer\n")
        saveEdit()
        assertHeaders([day])
        XCTAssertTrue(rows.firstMatch.label.contains("Island Beer"), "Got '\(rows.firstMatch.label)'")
        XCTAssertTrue(rows.firstMatch.label.hasSuffix("logged at \(time)"), "Expected \(time), got '\(rows.firstMatch.label)'")

        openEditOfTheShownDrink()
        setMinuteToZero()
        saveEdit()
        assertHeaders([day])
        // "11:29 PM" becomes "11:00 PM"; the space can be a narrow one.
        let minutes = try XCTUnwrap(time.range(of: ":[0-9]{2}", options: .regularExpression))
        let newTime = time.replacingCharacters(in: minutes, with: ":00")
        XCTAssertNotEqual(newTime, time)
        XCTAssertTrue(rows.firstMatch.label.hasSuffix("logged at \(newTime)"),
                      "Expected \(newTime), got '\(rows.firstMatch.label)'")
    }

    /// A new drink gets the zone of the phone. The migration default is the zone of the Mac, so only a launch in another
    /// zone can show it. Before 11:00 in Berlin the date there is the one of Kiritimati, so the time is checked too.
    func test_drinkLoggedInTheApp_keepsItsDate_afterTheFlight() throws {
        launch(zone: Self.kiritimati, ["-dp_uitest_dataset", "empty", "-dp_uitest_switch_zone", Self.honolulu])
        let start = Date.now
        logABeer()
        let end = Date.now
        openHistory()
        assertHeaders(["Today"])

        XCUIDevice.shared.press(.home)
        XCTAssertTrue(app.wait(for: .runningBackground, timeout: 10))
        app.activate()
        assertHeaders([dayTitle(of: .now, in: Self.kiritimati)])
        XCTAssertEqual(rows.count, 1)
        let times = [start, end].map { text($0, .dateTime.hour().minute(), in: Self.kiritimati) }
        let label = rows.firstMatch.label
        XCTAssertTrue(times.contains { label.hasSuffix("logged at \($0)") }, "Expected \(times), got '\(label)'")
    }

    // MARK: - Checks

    private static let noDrinks = "Alcohol-free day"

    private var rows: XCUIElementQuery {
        app.buttons.matching(NSPredicate(format: "label CONTAINS '500 ml'"))
    }

    /// The day headers from top to bottom, each beginning with its title.
    private func assertHeaders(_ titles: [String], line: UInt = #line) {
        let headers = app.descendants(matching: .any).matching(identifier: "history.dayHeader")
        let shown = NSPredicate { _, _ in
            MainActor.assumeIsolated {
                let labels = headers.allElementsBoundByIndex.map(\.label)
                return labels.count == titles.count && zip(labels, titles).allSatisfy { $0.hasPrefix($1) }
            }
        }
        let result = XCTWaiter().wait(for: [XCTNSPredicateExpectation(predicate: shown, object: nil)], timeout: 10)
        XCTAssertEqual(result, .completed,
                       "Expected \(titles), got \(headers.allElementsBoundByIndex.map(\.label))", line: line)
    }

    private func assertPickerShowsTomorrow() {
        let picker = app.datePickers.firstMatch
        for _ in 0..<5 where !picker.exists { app.swipeUp() }
        XCTAssertTrue(picker.waitForExistence(timeout: 5), "Edit Drink should show the date")
        let expected = text(.now, .dateTime.month(.abbreviated).day().year(), in: Self.kiritimati)
        XCTAssertTrue(picker.debugDescription.contains(expected), "Expected \(expected), got \(picker.debugDescription)")
    }

    /// The title of the day that `date` has in `zone`, on a phone in Honolulu.
    private func dayTitle(of date: Date, in zone: String) -> String {
        let style = Date.FormatStyle.dateTime.weekday(.wide).day().month(.abbreviated)
        let sameYear = calendar(zone).component(.year, from: date) == calendar(Self.honolulu).component(.year, from: date)
        return text(date, sameYear ? style : style.year(), in: zone)
    }

    /// `date` as the app shows it (English US) in `zone`.
    private func text(_ date: Date, _ style: Date.FormatStyle, in zone: String) -> String {
        var style = style.locale(Locale(identifier: UITestLocale.english.region))
        style.timeZone = calendar(zone).timeZone
        return date.formatted(style)
    }

    private func calendar(_ zone: String) -> Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: zone)!
        return calendar
    }

    // MARK: - Steps

    private func launchWithADrinkDatedTomorrow() {
        launch(zone: Self.honolulu, ["-dp_uitest_dataset", "tomorrow"])
    }

    private func launch(zone: String, _ arguments: [String]) {
        app = XCUIApplication.dpMake()
        app.launchEnvironment["TZ"] = zone
        app.launchArguments += ["-dp_onboarding_done", "YES", "-dp_uitest", "YES", "-dp_uitest_unit", "metric"]
        app.launchArguments += arguments
        app.launch()
    }

    private func openHistory() {
        let tab = app.dpTab("History")
        XCTAssertTrue(tab.waitForExistence(timeout: 10))
        tab.tap()
        XCTAssertTrue(rows.firstMatch.waitForExistence(timeout: 10), "History should list the beer")
    }

    private func openCalendar() {
        openHistory()
        app.historySegmentButton("Calendar").tap()
        XCTAssertTrue(app.historyCalendar.waitForExistence(timeout: 5))
    }

    /// Tomorrow can lie in the next month.
    private func selectTomorrow() {
        let tomorrow = calendar(Self.kiritimati).component(.day, from: .now)
        if tomorrow == 1 { app.buttons["DatePicker.NextMonth"].tap() }
        let cell = app.historyCalendar.collectionViews.firstMatch
            .buttons.containing(NSPredicate(format: "label == %@", String(tomorrow))).firstMatch
        XCTAssertTrue(cell.waitForExistence(timeout: 5))
        XCTAssertTrue(cell.isEnabled, "Tomorrow has a drink, so it can be selected")
        cell.tap()
    }

    private func openEditOfTheShownDrink() {
        rows.firstMatch.tap()
        XCTAssertTrue(app.navigationBars["Edit Drink"].waitForExistence(timeout: 5))
    }

    private func saveEdit() {
        let save = app.buttons["drinkForm.confirm"]
        XCTAssertTrue(save.waitForExistence(timeout: 5))
        save.tap()
        XCTAssertTrue(app.navigationBars["Edit Drink"].waitForNonExistence(timeout: 5), "Saving should go back")
    }

    /// The time is on the right of the picker, after the date. The query does not keep that order.
    private func setMinuteToZero() {
        let picker = app.datePickers.firstMatch
        for _ in 0..<5 where !(picker.exists && picker.isHittable) { app.swipeUp() }
        XCTAssertTrue(picker.waitForExistence(timeout: 5), "Edit Drink should show the date")
        picker.coordinate(withNormalizedOffset: CGVector(dx: 0.8, dy: 0.5)).tap()
        // Only the time has wheels in a date picker: hour, minute, AM or PM from left to right.
        let wheels = app.datePickers.pickerWheels
        XCTAssertTrue(wheels.firstMatch.waitForExistence(timeout: 5), "The time should open its wheels")
        XCTAssertEqual(wheels.count, 3)
        let minute = wheels.allElementsBoundByIndex.sorted { $0.frame.minX < $1.frame.minX }[1]
        minute.adjust(toPickerWheelValue: "00")
        // A tap outside closes the wheels.
        app.navigationBars["Edit Drink"].coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5)).tap()
        XCTAssertTrue(wheels.firstMatch.waitForNonExistence(timeout: 5))
    }

    private func deleteInEdit() {
        let delete = app.buttons["editDrink.delete"]
        scroll(to: delete)
        delete.tap()
        let confirm = app.buttons["confirmDeleteButton"].firstMatch
        XCTAssertTrue(confirm.waitForExistence(timeout: 5))
        confirm.tap()
        XCTAssertTrue(app.navigationBars["Edit Drink"].waitForNonExistence(timeout: 5))
    }

    /// Drags from low on the screen: a swipe from the centre lands on the serving wheels.
    private func scroll(to button: XCUIElement) {
        let window = app.windows.firstMatch.frame
        for _ in 0..<6 where !(button.exists && button.frame.maxY < window.maxY - 100) {
            app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.85)).press(
                forDuration: 0.05, thenDragTo: app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.25)))
            usleep(800_000) // let the scroll settle before reading frames
        }
        XCTAssertTrue(button.waitForExistence(timeout: 5))
    }

    private func logABeer() {
        let add = app.buttons["Add Drink"]
        XCTAssertTrue(add.waitForExistence(timeout: 10))
        add.tap()
        let beer = app.buttons["Beer"]
        XCTAssertTrue(beer.waitForExistence(timeout: 10))
        beer.tap()
        let save = app.buttons["drinkForm.confirm"]
        XCTAssertTrue(save.waitForExistence(timeout: 5))
        save.tap()
        XCTAssertTrue(save.waitForNonExistence(timeout: 5), "Saving should close the sheet")
    }
}
