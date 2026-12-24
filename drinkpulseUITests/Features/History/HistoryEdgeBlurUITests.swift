import XCTest

/// Content that scrolls behind the History header must be blurred over the full height of its
/// controls, not only behind the status bar. The automatic edge effect style stops at the status
/// bar when the header holds only glass controls: in Calendar, and in List while search is active.
@MainActor
final class HistoryEdgeBlurUITests: XCTestCase {
    private var app: XCUIApplication!

    override func setUpWithError() throws {
        continueAfterFailure = false
    }

    func test_calendar_blursContentBesideThePicker() throws {
        launchAndOpenHistory()
        app.historySegmentButton("Calendar").tap()
        XCTAssertTrue(app.historyCalendar.waitForExistence(timeout: 10))

        // Left of the picker, without its lowest part, where the blur fades out.
        let picker = app.historySegment.frame
        let region = CGRect(x: 20, y: picker.minY, width: picker.minX - 28, height: picker.height * 0.75)
        // The month title is the top row of the calendar.
        try assertContentStaysBlurred(in: region, headerBottom: picker.maxY) {
            let calendar = app.historyCalendar.frame
            return [CGRect(x: calendar.minX, y: calendar.minY + 12, width: calendar.width, height: 20)]
        }
    }

    func test_activeSearch_blursListBetweenFieldAndScopes() throws {
        launchAndOpenHistory()
        try assertContentStaysBlurred(in: activateSearch(), headerBottom: scopeFrame.maxY, content: rowTexts)
    }

    func test_searchResults_blurListBetweenFieldAndScopes() throws {
        launchAndOpenHistory()
        let region = activateSearch()
        app.historyScopeButton("Unnamed").tap()
        XCTAssertTrue(app.historySearchResults.waitForExistence(timeout: 5))
        try assertContentStaysBlurred(in: region, headerBottom: scopeFrame.maxY, content: rowTexts)
    }

    // MARK: - Helpers

    private func launchAndOpenHistory() {
        app = XCUIApplication.dpMake()
        app.launchArguments += [
            "-dp_onboarding_done", "YES",
            "-dp_uitest", "YES",
            "-dp_uitest_unit", "metric",
            "-dp_uitest_dataset", "paginationstress",
        ]
        app.launch()
        let tab = app.dpTab("History")
        XCTAssertTrue(tab.waitForExistence(timeout: 10))
        tab.tap()
        XCTAssertTrue(app.historySegment.waitForExistence(timeout: 10))
    }

    private var scopeFrame: CGRect {
        app.historyScopeButton("All").frame
    }

    /// Opens search and returns the strip between the search field and the scope bar.
    private func activateSearch() -> CGRect {
        XCTAssertTrue(app.historySearchField.waitForExistence(timeout: 10))
        app.historySearchField.tap()
        XCTAssertTrue(app.historyScopeButton("All").waitForExistence(timeout: 5))
        _ = app.keyboards.firstMatch.waitForExistence(timeout: 5)
        let field = app.historySearchField.frame
        return CGRect(x: 20, y: field.maxY + 1, width: app.frame.width - 40, height: scopeFrame.minY - field.maxY - 2)
    }

    /// The part of each drink row that holds its two lines of text.
    private func rowTexts() -> [CGRect] {
        app.buttons.matching(NSPredicate(format: "label CONTAINS %@", "330 ml"))
            .allElementsBoundByIndex.map { $0.frame.insetBy(dx: 0, dy: $0.frame.height / 4) }
    }

    /// Scrolls in small steps and measures `region` at each step. `content` gives the frames of the
    /// text that scrolls: at least one step must have text in `region`, or the test proves nothing.
    private func assertContentStaysBlurred(
        in region: CGRect, headerBottom: CGFloat, file: StaticString = #filePath, line: UInt = #line,
        content: () -> [CGRect]
    ) throws {
        XCTAssertGreaterThan(region.width, 40, "Region \(region) is too narrow", file: file, line: line)
        XCTAssertGreaterThan(region.height, 4, "Region \(region) is too low", file: file, line: line)
        var stepsWithContent = 0
        let below = CGRect(x: 20, y: headerBottom + 20, width: app.frame.width - 40, height: 150)
        var behind: [Int] = []
        for _ in 0 ..< 6 {
            scrollUp()
            let screenshot = XCUIScreen.main.screenshot()
            if content().contains(where: { $0.intersects(region) }) { stepsWithContent += 1 }
            behind.append(try ScreenSharpness.measure(in: screenshot, region: region, width: app.frame.width))
            let visible = try ScreenSharpness.measure(in: screenshot, region: below, width: app.frame.width)
            XCTAssertGreaterThan(visible, ScreenSharpness.threshold,
                                 "Content below the header should be sharp", file: file, line: line)
        }
        XCTAssertGreaterThan(stepsWithContent, 0, "No text scrolled behind the header", file: file, line: line)
        let sharpest = behind.max() ?? 0
        XCTAssertLessThan(sharpest, ScreenSharpness.threshold,
                          "Content behind the header is not blurred: \(behind)", file: file, line: line)
    }

    /// Drags in the page margin, so that no row or day is tapped.
    private func scrollUp() {
        let start = app.coordinate(withNormalizedOffset: .zero).withOffset(CGVector(dx: 8, dy: 440))
        start.press(forDuration: 0.05, thenDragTo: start.withOffset(CGVector(dx: 0, dy: -30)),
                    withVelocity: 200, thenHoldForDuration: 0.3)
    }
}
