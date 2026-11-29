import XCTest

@MainActor
extension HistoryInteractionUITests {

    // MARK: - Segmented control: List ↔ Calendar (directional transition)

    func test_segmentSwitch_alternatingDirection_endsInCorrectState() throws {
        launchApp()
        openHistoryTab()

        let sequence = ["Calendar", "List", "Calendar", "List", "Calendar", "List"]
        for label in sequence {
            tapSegment(label)
            if label == "Calendar" {
                let todayCell = calendarDayCell(forTodayNumber: currentDayNumber())
                XCTAssertTrue(todayCell.waitForExistence(timeout: 5),
                              "Calendar segment should render today's day cell after tap to '\(label)'")
            } else {
                XCTAssertTrue(eventButton(containing: "500 ml").waitForExistence(timeout: 5),
                              "List segment should show the seeded beer row after tap to '\(label)'")
                XCTAssertTrue(todayHeader.exists,
                              "List segment should show the 'Today' section header after tap to '\(label)'")
            }
        }
    }

    /// ADR-0015: the content swaps in the same instant as the tap; there is no delay to wait out.
    func test_segmentSwitch_swapsContentImmediately() throws {
        launchApp()
        openHistoryTab()
        let swapTimeout: TimeInterval = 0.3
        XCTAssertTrue(app.historyList.waitForExistence(timeout: 10), "List page should show first")

        for round in 1...2 {
            app.historySegmentButton("Calendar").tap()
            XCTAssertTrue(app.historyCalendar.waitForExistence(timeout: swapTimeout),
                          "Round \(round): the calendar page should appear within \(swapTimeout) s of the tap")
            XCTAssertFalse(app.historyList.exists,
                           "Round \(round): the list page should be gone in the same instant")
            XCTAssertTrue(app.historySegmentButton("Calendar").isSelected,
                          "Round \(round): Calendar should be the selected segment")

            app.historySegmentButton("List").tap()
            XCTAssertTrue(app.historyList.waitForExistence(timeout: swapTimeout),
                          "Round \(round): the list page should return within \(swapTimeout) s of the tap")
            XCTAssertFalse(app.historyCalendar.exists,
                           "Round \(round): the calendar page should be gone in the same instant")
        }
        XCTAssertTrue(app.historySearchField.waitForExistence(timeout: 5),
                      "The List page shows the search field again")
    }

    func test_segmentSwitch_rapidRepeatedTaps_endsInCorrectState() throws {
        launchApp()
        openHistoryTab()

        for label in ["Calendar", "List", "Calendar", "List"] {
            let segmentButton = app.historySegmentButton(label)
            XCTAssertTrue(segmentButton.waitForExistence(timeout: 5),
                          "History segment '\(label)' should exist")
            segmentButton.tap()
        }

        XCTAssertTrue(eventButton(containing: "500 ml").waitForExistence(timeout: 5),
                      "After a rapid tap burst ending on List, the seeded beer row should be visible")
        XCTAssertTrue(todayHeader.waitForExistence(timeout: 5),
                      "After a rapid tap burst ending on List, the 'Today' section header should be visible")
    }

    /// A burst ending on Calendar must land on Calendar.
    func test_segmentSwitch_rapidTapsEndingOnCalendar_showsCalendar() throws {
        launchApp()
        openHistoryTab()
        XCTAssertTrue(eventButton(containing: "500 ml").waitForExistence(timeout: 10),
                      "List should show the seeded beer row before the burst")

        for label in ["Calendar", "List", "Calendar", "List", "Calendar"] {
            app.historySegmentButton(label).tap()
        }

        let todayCell = calendarDayCell(forTodayNumber: currentDayNumber())
        XCTAssertTrue(todayCell.waitForExistence(timeout: 5),
                      "After a rapid burst ending on Calendar, the calendar should be shown")
        XCTAssertTrue(app.historySegmentButton("Calendar").isSelected,
                      "The picker should still show Calendar once the content has caught up")
    }

    func test_segmentSwitch_withEmptyState_transitionsCorrectly() throws {
        launchApp()
        openHistoryTab()

        let row = eventButton(containing: "500 ml")
        XCTAssertTrue(row.waitForExistence(timeout: 10),
                      "Seeded beer row should be present before deleting")
        row.press(forDuration: 1.2)

        let delete = app.buttons["Delete"]
        XCTAssertTrue(delete.waitForExistence(timeout: 5),
                      "Context menu should offer a 'Delete' action")
        delete.tap()

        let confirm = app.buttons["confirmContextDeleteButton"].firstMatch
        XCTAssertTrue(confirm.waitForExistence(timeout: 5),
                      "Context-menu Delete should open a confirmation, not delete immediately")
        confirm.tap()

        XCTAssertTrue(waitForBeerRowCount(0, timeout: 5),
                      "Delete, once confirmed, should remove the only beer row")
        XCTAssertTrue(app.staticTexts["No Drinks Yet"].waitForExistence(timeout: 5),
                      "List's empty state should appear after deleting the only event")

        tapSegment("Calendar")
        let todayCell = calendarDayCell(forTodayNumber: currentDayNumber())
        XCTAssertTrue(todayCell.waitForExistence(timeout: 5),
                      "Calendar should render today's day cell correctly with zero events")

        tapSegment("List")
        XCTAssertTrue(app.staticTexts["No Drinks Yet"].waitForExistence(timeout: 5),
                      "The empty state should survive the round trip through the same transition container")
    }

    func test_segmentSwitch_withManyEvents_endsInCorrectState() throws {
        launchApp(dataset: "multiday")
        openHistoryTab()

        XCTAssertTrue(eventButton(containing: "500 ml").waitForExistence(timeout: 10),
                      "List should show today's seeded 500 ml beer row from the multiday fixture")

        tapSegment("Calendar")
        let todayCell = calendarDayCellForToday()
        XCTAssertTrue(todayCell.waitForExistence(timeout: 5),
                      "Calendar should render today's day cell with the larger multiday fixture")

        tapSegment("List")
        XCTAssertTrue(eventButton(containing: "500 ml").waitForExistence(timeout: 5),
                      "Returning to List should show today's beer row again")
    }
}
