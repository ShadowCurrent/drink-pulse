import XCTest

/// The guideline row on Settings pushes `GuidelineSelectionView`; choosing an option pops back and
/// persists. The list has the brand colours in both appearances.
@MainActor
final class GuidelinePickerUITests: XCTestCase {
    private var app: XCUIApplication!

    override func setUpWithError() throws {
        continueAfterFailure = false
    }

    // MARK: - Tests

    func test_guidelinePicker_marksCurrentChoiceSelected() throws {
        launchApp()
        openSettings()
        openGuidelinePicker()

        let who = option("WHO (Global)")
        XCTAssertTrue(who.waitForExistence(timeout: 5), "WHO option should be listed")
        XCTAssertTrue(who.isSelected,
                      "The current guideline (WHO) must expose the .isSelected trait")

        let germany = option("Germany (DHS)")
        XCTAssertTrue(germany.waitForExistence(timeout: 5), "Germany option should be listed")
        XCTAssertFalse(germany.isSelected,
                       "A guideline that is not the current choice must not be marked selected")
    }

    func test_guidelinePicker_selectingPopsBack_andPersists() throws {
        launchApp()
        openSettings()
        openGuidelinePicker()

        let germany = option("Germany (DHS)")
        XCTAssertTrue(germany.waitForExistence(timeout: 5), "Germany option should be listed")
        germany.tap()

        XCTAssertTrue(app.navigationBars["Guideline"].waitForNonExistence(timeout: 5),
                      "Choosing an option should pop back to Settings")
        XCTAssertTrue(app.navigationBars["Settings"].waitForExistence(timeout: 5),
                      "Settings should be on screen after the pop")
        XCTAssertTrue(guidelineRowText().contains("Germany (DHS)"),
                      "Guideline row should show the new choice, got '\(guidelineRowText())'")

        app.tabBars.buttons["History"].tap()
        openSettings()
        XCTAssertTrue(guidelineRowText().contains("Germany (DHS)"),
                      "Guideline choice should persist across a tab round-trip")

        openGuidelinePicker()
        XCTAssertTrue(option("Germany (DHS)").waitForExistence(timeout: 5))
        XCTAssertTrue(option("Germany (DHS)").isSelected,
                      "The newly chosen guideline must expose the .isSelected trait")
        XCTAssertFalse(option("WHO (Global)").isSelected,
                       "The previously chosen guideline must no longer be marked selected")
    }

    func test_guidelinePicker_optionsShowThresholdSummary() throws {
        launchApp()
        openSettings()
        openGuidelinePicker()

        for name in Self.selectableNames {
            let element = option(name)
            XCTAssertTrue(element.waitForExistence(timeout: 5), "'\(name)' option should be listed")
            XCTAssertTrue(element.label.contains("g/week"),
                          "'\(name)' option should show its threshold summary, got '\(element.label)'")
        }
    }

    /// The pushed list uses the same brand page and row colours as Settings and Edit Drink.
    func test_guidelineList_pageMatchesSettings_inLight() throws {
        let (settings, list) = try coloursOnSettingsAndList(scheme: "light")
        XCTAssertLessThanOrEqual(settings.page.distance(to: list.page), 2,
                                 "Settings page \(settings.page), list page \(list.page)")
    }

    func test_guidelineList_pageMatchesSettings_inDark() throws {
        let (settings, list) = try coloursOnSettingsAndList(scheme: "dark")
        XCTAssertLessThanOrEqual(settings.page.distance(to: list.page), 2,
                                 "Settings page \(settings.page), list page \(list.page)")
    }

    /// Dark only: in Light the brand row is the system white, so the colours cannot differ.
    func test_guidelineList_rowMatchesSettings_inDark() throws {
        let (settings, list) = try coloursOnSettingsAndList(scheme: "dark")
        XCTAssertLessThanOrEqual(settings.row.distance(to: list.row), 2,
                                 "Settings row \(settings.row), list row \(list.row)")
    }

    // MARK: - Helpers

    private typealias Colours = (page: ScreenColour, row: ScreenColour)

    private func coloursOnSettingsAndList(scheme: String) throws -> (settings: Colours, list: Colours) {
        launchApp(extra: ["-dp_color_scheme", scheme])
        openSettings()
        XCTAssertTrue(guidelineRow.waitForExistence(timeout: 5))
        let settings = try sampleColours(row: guidelineRow)

        openGuidelinePicker()
        let germany = option("Germany (DHS)")
        XCTAssertTrue(germany.waitForExistence(timeout: 5))
        XCTAssertTrue(app.navigationBars["Settings"].waitForNonExistence(timeout: 5))
        return (settings, try sampleColours(row: germany))
    }

    /// The page colour in the side margin next to `row`, and the row colour just inside its top edge.
    private func sampleColours(row: XCUIElement) throws -> Colours {
        let frame = row.frame
        let screenshot = app.screenshot()
        return (
            try ScreenColour(in: screenshot, at: CGPoint(x: 4, y: frame.midY), width: app.frame.width),
            try ScreenColour(in: screenshot, at: CGPoint(x: frame.midX, y: frame.minY + 4), width: app.frame.width)
        )
    }

    private static let selectableNames = [
        "WHO (Global)", "Germany (DHS)", "UK (NHS)", "US (NIAAA)", "Australia (NHMRC)", "Canada (Health Canada)",
    ]

    private func launchApp(extra: [String] = []) {
        app = XCUIApplication.dpMake()
        app.launchArguments += [
            "-dp_onboarding_done", "YES",
            "-dp_uitest", "YES",
        ] + extra
        app.launch()
    }

    private func openSettings() {
        let settingsTab = app.tabBars.buttons["Settings"]
        XCTAssertTrue(settingsTab.waitForExistence(timeout: 10),
                      "Settings tab should be accessible after launch")
        settingsTab.tap()
        XCTAssertTrue(app.navigationBars["Settings"].waitForExistence(timeout: 5),
                      "Settings navigation bar should appear")
    }

    private var guidelineRow: XCUIElement {
        app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Guideline'")).firstMatch
    }

    /// Label and value together: the picker row may expose the choice in either.
    private func guidelineRowText() -> String {
        let row = guidelineRow
        _ = row.waitForExistence(timeout: 5)
        return "\(row.label) \(row.value as? String ?? "")"
    }

    private func openGuidelinePicker() {
        XCTAssertTrue(guidelineRow.waitForExistence(timeout: 5),
                      "Settings guideline row should be tappable")
        guidelineRow.tap()
        XCTAssertTrue(app.navigationBars["Guideline"].waitForExistence(timeout: 5),
                      "Guideline option list should be pushed")
    }

    private func option(_ name: String) -> XCUIElement {
        app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", name)).firstMatch
    }
}
