import XCTest

/// Accessibility tree of the Insights charts (quick-261206-k7q, audit item M6 / OBS-A).
///
/// - B1 (owner decision 2026-12-06): future slots of the current period are drawn but hidden from
///   VoiceOver, so VoiceOver reaches one mark per elapsed day (or month), today inclusive.
@MainActor
final class InsightsChartAccessibilityUITests: XCTestCase {
    private static let areaChartLabel = "Alcohol Over Time"
    private static let ruleLabels: Set<String> = ["Daily limit", "Daily average"]
    private var app: XCUIApplication!

    override func setUpWithError() throws {
        continueAfterFailure = false
    }

    private func launchAndOpenInsights() {
        app = XCUIApplication()
        app.launchArguments += [
            "-dp_onboarding_done", "YES",
            "-dp_uitest", "YES",
            "-dp_uitest_dataset", "multiday",
        ]
        app.launch()
        let tab = app.tabBars.buttons["Insights"]
        XCTAssertTrue(tab.waitForExistence(timeout: 10), "Insights tab should be visible")
        tab.tap()
        XCTAssertTrue(app.navigationBars["Insights"].waitForExistence(timeout: 5))
    }

    private var areaChart: XCUIElement {
        app.descendants(matching: .any).matching(
            NSPredicate(format: "label == %@", Self.areaChartLabel)
        ).firstMatch
    }

    /// Selects `period` in the segmented picker and returns the area chart once it is shown.
    @discardableResult
    private func select(_ period: String) -> XCUIElement {
        let picker = app.segmentedControls.firstMatch
        XCTAssertTrue(picker.waitForExistence(timeout: 10), "Period picker should exist")
        picker.buttons[period].tap()
        let chart = areaChart
        XCTAssertTrue(chart.waitForExistence(timeout: 5), "Area chart should be shown for \(period)")
        return chart
    }

    /// The labelled day (or month) marks of the area chart, without the limit rule.
    private func dayMarks(in chart: XCUIElement) -> [XCUIElement] {
        chart.children(matching: .any).allElementsBoundByIndex
            .filter { !Self.ruleLabels.contains($0.label) }
    }

    /// Elapsed slots of the current period, today or the current month inclusive.
    private func expectedElapsedSlots(_ period: String) -> Int {
        let cal = Calendar.current
        let now = Date.now
        switch period {
        case "Week": return (cal.component(.weekday, from: now) - cal.firstWeekday + 7) % 7 + 1
        case "Month": return cal.component(.day, from: now)
        default: return cal.component(.month, from: now)
        }
    }

    // MARK: - B1: future slots

    /// In the current Week, Month and Year the area chart exposes exactly the elapsed slots. The
    /// expected count is taken before and after reading the marks: a midnight crossing between the
    /// two changes it, and either value is then correct.
    func test_currentPeriods_exposeOnlyElapsedSlots() throws {
        launchAndOpenInsights()
        for period in ["Week", "Month", "Year"] {
            let chart = select(period)
            let before = expectedElapsedSlots(period)
            let marks = dayMarks(in: chart)
            let after = expectedElapsedSlots(period)
            XCTAssertTrue(marks.count == before || marks.count == after,
                          "\(period): expected \(before) elapsed marks, got \(marks.count)")
            for mark in marks {
                XCTAssertFalse(mark.label.isEmpty, "\(period): a mark must have a label")
                XCTAssertFalse((mark.value as? String ?? "").isEmpty,
                               "\(period): mark '\(mark.label)' must have a value")
            }
        }
    }
}
