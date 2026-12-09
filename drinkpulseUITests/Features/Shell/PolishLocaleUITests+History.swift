import XCTest

/// History date and time output under `pl_PL` (UIT-03, D-13).
extension PolishLocaleUITests {
    func test_historyToday_underPolishLocale_showsHeaderAndRowTime() throws {
        launch()
        openHistory()

        // App-owned English string; the header keeps it under (pl).
        let todayHeader = app.descendants(matching: .any).matching(identifier: "history.dayHeader")
            .matching(NSPredicate(format: "label BEGINSWITH %@", "Today")).firstMatch
        XCTAssertTrue(todayHeader.waitForExistence(timeout: 10),
                      "Today's day header should exist under pl_PL")

        // The seeded default beer row; its spoken label ends with "logged at <time>".
        let row = app.descendants(matching: .any)
            .matching(NSPredicate(format: "label CONTAINS %@", "logged at")).firstMatch
        XCTAssertTrue(row.waitForExistence(timeout: 5), "The seeded row should be listed under pl_PL")
        let label = row.label
        XCTAssertNotNil(label.range(of: #"logged at \d{1,2}[:.]\d{2}"#, options: .regularExpression),
                        "The row label should carry a time text, got '\(label)'")

        // Fixture-only text, kept as evidence of the formats seen under pl_PL.
        let evidence = XCTAttachment(string: "header: \(todayHeader.label)\nrow: \(label)")
        evidence.name = "pl_PL History output"
        evidence.lifetime = .keepAlways
        add(evidence)
    }

    func test_historyCalendarToday_underPolishLocale_matchesByDayNumber() throws {
        launch()
        openHistory()

        let calendarSegment = app.historySegmentButton("Calendar")
        XCTAssertTrue(calendarSegment.waitForExistence(timeout: 5),
                      "History segment 'Calendar' should exist")
        calendarSegment.tap()

        // Matched by the day number, never by the system-formatted (Polish) cell label.
        let day = String(UITestCalendar.app.component(.day, from: .now))
        let todayCell = app.descendants(matching: .any)[HistoryUIID.calendar].collectionViews.firstMatch
            .buttons.containing(NSPredicate(format: "label == %@", day)).firstMatch
        XCTAssertTrue(todayCell.waitForExistence(timeout: 10),
                      "The calendar should show today's cell (day \(day)) under pl_PL")
    }

    private func openHistory() {
        let tab = app.tabBars.buttons["History"]
        XCTAssertTrue(tab.waitForExistence(timeout: 10), "History tab should exist")
        tab.tap()
    }
}
