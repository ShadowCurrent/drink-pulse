import XCTest

/// The Preferences pickers at AX5 push an option list in the brand colours; choosing an option pops
/// back and changes the value. One picker (Volume Unit) stands for all five: they share one component.
@MainActor
final class PreferencePickerAX5UITests: XCTestCase {
    private var app: XCUIApplication!

    override func setUpWithError() throws {
        continueAfterFailure = false
    }

    // MARK: - Tests

    func test_volumeUnit_atAX5_selectingPopsBack_andMarksNewChoice() throws {
        launchAndOpenSettings(scheme: "system")
        XCTAssertEqual(row.label, "Volume Unit")
        XCTAssertEqual(row.value as? String, "Millilitres (ml)")

        openList()
        XCTAssertTrue(option("Millilitres (ml)").isSelected, "The current unit must expose .isSelected")
        XCTAssertFalse(option("US fl oz").isSelected, "Another unit must not be marked selected")
        option("US fl oz").tap()

        XCTAssertTrue(app.navigationBars["Settings"].waitForExistence(timeout: 5),
                      "Choosing an option should pop back to Settings")
        XCTAssertTrue(row.waitForExistence(timeout: 5))
        XCTAssertEqual(row.value as? String, "US fl oz", "The row should show the new unit")

        openList()
        XCTAssertTrue(option("US fl oz").isSelected, "The new unit must expose .isSelected")
        XCTAssertFalse(option("Millilitres (ml)").isSelected, "The old unit must no longer be selected")
    }

    func test_volumeUnitList_atAX5_pageMatchesSettings_inLight() throws {
        let (settings, list) = try coloursOnSettingsAndList(scheme: "light")
        XCTAssertLessThanOrEqual(settings.page.distance(to: list.page), 2,
                                 "Settings page \(settings.page), list page \(list.page)")
    }

    func test_volumeUnitList_atAX5_pageMatchesSettings_inDark() throws {
        let (settings, list) = try coloursOnSettingsAndList(scheme: "dark")
        XCTAssertLessThanOrEqual(settings.page.distance(to: list.page), 2,
                                 "Settings page \(settings.page), list page \(list.page)")
    }

    /// Dark only: in Light the brand row is the system white, so the colours cannot differ.
    func test_volumeUnitList_atAX5_rowMatchesSettings_inDark() throws {
        let (settings, list) = try coloursOnSettingsAndList(scheme: "dark")
        XCTAssertLessThanOrEqual(settings.row.distance(to: list.row), 2,
                                 "Settings row \(settings.row), list row \(list.row)")
    }

    // MARK: - Helpers

    private typealias Colours = (page: ScreenColour, row: ScreenColour)

    private func coloursOnSettingsAndList(scheme: String) throws -> (settings: Colours, list: Colours) {
        launchAndOpenSettings(scheme: scheme)
        let settings = try sampleColours(row: row)
        openList()
        return (settings, try sampleColours(row: option("US fl oz")))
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

    private var row: XCUIElement {
        app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Volume Unit'")).firstMatch
    }

    private func option(_ name: String) -> XCUIElement {
        app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", name)).firstMatch
    }

    private func launchAndOpenSettings(scheme: String) {
        app = XCUIApplication.dpMake()
        app.launchArguments += [
            "-dp_onboarding_done", "YES",
            "-dp_uitest", "YES",
            "-dp_color_scheme", scheme,
            "-UIPreferredContentSizeCategoryName", AuditLaunch.ax5Category,
        ]
        app.launch()
        let settingsTab = app.tabBars.buttons["Settings"]
        XCTAssertTrue(settingsTab.waitForExistence(timeout: 10))
        settingsTab.tap()
        XCTAssertTrue(app.navigationBars["Settings"].waitForExistence(timeout: 5))
        scrollRowBetweenBars()
    }

    /// Slow drags, so the whole row ends up clear of both bars and its pixels can be sampled.
    private func scrollRowBetweenBars() {
        let top = app.navigationBars["Settings"].frame.maxY
        let bottom = app.tabBars.firstMatch.frame.minY
        let start = app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.6))
        for _ in 0..<15 {
            if row.exists, row.frame.minY > top, row.frame.maxY < bottom { return }
            start.press(forDuration: 0.1, thenDragTo: start.withOffset(CGVector(dx: 0, dy: -150)),
                        withVelocity: .slow, thenHoldForDuration: 0.2)
        }
        XCTFail("The Volume Unit row should scroll between the bars")
    }

    private func openList() {
        row.tap()
        XCTAssertTrue(app.navigationBars["Volume Unit"].waitForExistence(timeout: 5),
                      "The option list should be pushed")
        XCTAssertTrue(app.navigationBars["Settings"].waitForNonExistence(timeout: 5))
        XCTAssertTrue(option("US fl oz").waitForExistence(timeout: 5))
    }
}
