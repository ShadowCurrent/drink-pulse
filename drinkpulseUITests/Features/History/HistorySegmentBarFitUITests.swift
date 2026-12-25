import XCTest

/// The List / Calendar control must sit inside the navigation bar. An interactive pop clips the
/// bar's content to the bar, so a control that overhangs it shows a cut top edge while the user
/// swipes back from Edit Drink. The `-dp_uitest` store holds one seeded 500 ml beer, so the List
/// shows the stacked search bar.
@MainActor
final class HistorySegmentBarFitUITests: XCTestCase {
    private var app: XCUIApplication!

    override func setUpWithError() throws {
        continueAfterFailure = false
    }

    private func launchHistory() {
        app = XCUIApplication.dpMake()
        app.launchArguments += [
            "-dp_onboarding_done", "YES",
            "-dp_uitest", "YES",
            "-dp_uitest_unit", "metric",
        ]
        app.launch()
        let tab = app.dpTab("History")
        XCTAssertTrue(tab.waitForExistence(timeout: 10))
        tab.tap()
        XCTAssertTrue(app.historySegment.waitForExistence(timeout: 10))
    }

    func test_segment_staysInsideNavigationBar_onList() throws {
        launchHistory()
        XCTAssertTrue(app.historySearchField.waitForExistence(timeout: 10),
                      "The List with events shows the stacked search bar")
        assertSegmentInsideBar()
    }

    func test_segment_staysInsideNavigationBar_onCalendar() throws {
        launchHistory()
        app.historySegmentButton("Calendar").tap()
        XCTAssertTrue(app.historyCalendar.waitForExistence(timeout: 10))
        assertSegmentInsideBar()
    }

    private func assertSegmentInsideBar(file: StaticString = #filePath, line: UInt = #line) {
        let bar = app.navigationBars
            .containing(.segmentedControl, identifier: HistoryUIID.segment).firstMatch
        XCTAssertTrue(bar.exists, "The History navigation bar holds the segment",
                      file: file, line: line)
        let segment = app.historySegment.frame
        let barFrame = bar.frame
        XCTAssertGreaterThanOrEqual(segment.minY, barFrame.minY,
                                    "Segment \(segment) overhangs the bar top \(barFrame)",
                                    file: file, line: line)
        XCTAssertLessThanOrEqual(segment.maxY, barFrame.maxY,
                                 "Segment \(segment) overhangs the bar bottom \(barFrame)",
                                 file: file, line: line)
        XCTAssertGreaterThanOrEqual(segment.height, 44,
                                    "Segment \(segment) is below the 44 pt minimum hit target",
                                    file: file, line: line)
    }
}
