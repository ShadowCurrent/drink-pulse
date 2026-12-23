import XCTest

/// Deleting the oldest drink from the calendar shortens the range the calendar can show. UIKit
/// raises an exception for a day outside of that range, so the calendar must leave it first.
@MainActor
extension HistorySwipeActionsUITests {

    func test_deletingTheOldestDrink_inTheCalendar_returnsToToday() throws {
        app = XCUIApplication.dpMake()
        app.launchArguments += [
            "-dp_onboarding_done", "YES", "-dp_uitest", "YES", "-dp_uitest_dataset", "outsidewindow",
        ]
        app.launch()
        app.dpTab("History").tap()
        app.historySegmentButton("Calendar").tap()
        XCTAssertTrue(app.historyCalendar.waitForExistence(timeout: 10))

        // The oldest drink of the dataset is 40 days old.
        let calendar = Calendar.current
        let oldest = try XCTUnwrap(calendar.date(byAdding: .day, value: -40, to: .now))
        let month = try XCTUnwrap(calendar.dateInterval(of: .month, for: .now)?.start)
        let oldestMonth = try XCTUnwrap(calendar.dateInterval(of: .month, for: oldest)?.start)
        let months = try XCTUnwrap(calendar.dateComponents([.month], from: oldestMonth, to: month).month)
        let grid = app.historyCalendar.collectionViews.firstMatch
        for _ in 0..<months {
            grid.swipeRight()
            sleep(1) // The page settles; the grid has no element that says so.
        }
        let number = String(calendar.component(.day, from: oldest))
        grid.buttons.containing(NSPredicate(format: "label == %@", number)).firstMatch.tap()
        let row = app.buttons.matching(NSPredicate(format: "label CONTAINS %@", "777 ml")).firstMatch
        XCTAssertTrue(row.waitForExistence(timeout: 5), "The oldest drink is listed under its day")
        if !row.isHittable { app.dpScroll(by: 200) }

        row.swipeLeft()
        let delete = app.buttons["Delete"].firstMatch
        if delete.waitForExistence(timeout: 3) { delete.tap() }

        XCTAssertTrue(row.waitForNonExistence(timeout: 5), "The drink is deleted")
        XCTAssertEqual(app.state, .runningForeground)
        XCTAssertTrue(app.buttons["history.calendar.today"].firstMatch.waitForNonExistence(timeout: 5),
                      "The calendar is back on today")
    }
}
