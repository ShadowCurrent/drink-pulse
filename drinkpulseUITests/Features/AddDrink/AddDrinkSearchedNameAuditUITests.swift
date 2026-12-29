import XCTest

/// Accessibility of logging a drink under a searched name (plan 0056): the types offered when
/// nothing matches, the Add row below partial matches, and the pushed type choice.
///
/// Every audit type, light and dark at the default text size and light at AX5; every reported issue
/// fails the test. The only exemption is the one Add Drink already has for the system search field.
///
/// `performAccessibilityAudit` reports nothing about the list while a search is active, not even text
/// without contrast. The audits of step 1 therefore open the sheet with the phrase already in the
/// field (`-dp_uitest_add_drink_search`): the same rows, without an active search. The other tests
/// type into the real field.
@MainActor
final class AddDrinkSearchedNameAuditUITests: XCTestCase {
    private static let longPhrase = "Browar Zamkowy Racibórz Wielozbożowe Niefiltrowane 2026"

    private var app: XCUIApplication!

    override func setUpWithError() throws {
        // Collect every issue of a pass; each is its own failure.
        continueAfterFailure = true
    }

    // MARK: - Nothing matches

    func test_noMatch_standard_hasNoAuditIssues() throws {
        guard showNoMatch() else { return }
        try audit("Add Drink no match", variant: "standard")
    }

    func test_noMatch_dark_hasNoAuditIssues() throws {
        guard showNoMatch(appearance: .dark) else { return }
        try audit("Add Drink no match", variant: "dark")
    }

    func test_noMatch_ax5_hasNoAuditIssues() throws {
        guard showNoMatch(contentSizeCategory: AuditLaunch.ax5Category) else { return }
        try audit("Add Drink no match", variant: "ax5")
    }

    // MARK: - Something matches

    func test_partialMatch_standard_hasNoAuditIssues() throws {
        guard showPartialMatch() else { return }
        try audit("Add Drink partial match", variant: "standard")
    }

    func test_partialMatch_dark_hasNoAuditIssues() throws {
        guard showPartialMatch(appearance: .dark) else { return }
        try audit("Add Drink partial match", variant: "dark")
    }

    /// One match only: with the three of "Tysk" the list has to be scrolled at AX5, and the audit then
    /// reports the contrast of rows that lie under the system's glass navigation bar.
    func test_partialMatch_ax5_hasNoAuditIssues() throws {
        guard showPartialMatch("Guinnes", contentSizeCategory: AuditLaunch.ax5Category) else { return }
        try audit("Add Drink partial match", variant: "ax5")
    }

    // MARK: - Type choice

    func test_typeChoice_standard_hasNoAuditIssues() throws {
        guard showTypeChoice() else { return }
        try audit("Drink Type", variant: "standard")
    }

    func test_typeChoice_dark_hasNoAuditIssues() throws {
        guard showTypeChoice(appearance: .dark) else { return }
        try audit("Drink Type", variant: "dark")
    }

    func test_typeChoice_ax5_hasNoAuditIssues() throws {
        guard showTypeChoice(contentSizeCategory: AuditLaunch.ax5Category) else { return }
        try audit("Drink Type", variant: "ax5")
    }

    // MARK: - Labels and layout

    func test_longPhrase_ax5_wraps_andTheFirstTypeIsReachable() throws {
        guard openAddDrink(contentSizeCategory: AuditLaunch.ax5Category) else { return }
        let recentHeader = app.staticTexts["addDrink.section.recent"]
        XCTAssertTrue(recentHeader.waitForExistence(timeout: 5))
        let oneLine = recentHeader.frame.height

        app.searchDrinks(for: Self.longPhrase)
        XCTAssertTrue(logAsHeader.waitForExistence(timeout: 5))
        XCTAssertEqual(logAsHeader.label, "Log “\(Self.longPhrase)” as")
        let header = logAsHeader.frame
        let window = app.windows.firstMatch.frame
        XCTAssertGreaterThan(header.height, oneLine * 2, "The phrase wraps instead of being cut off")
        XCTAssertGreaterThanOrEqual(header.minX, window.minX)
        XCTAssertLessThanOrEqual(header.maxX, window.maxX, "The header stays inside the window")

        let beer = app.buttons["addDrink.type.beer"]
        scrollTo(beer)
        beer.tapWhenHittable()
        XCTAssertTrue(app.navigationBars["Beer"].waitForExistence(timeout: 5))
        XCTAssertEqual(app.textFields["Custom Name"].value as? String, Self.longPhrase)
    }

    func test_addRow_isAButtonWithThePhraseAsItsLabel() throws {
        guard openAddDrink(contentSizeCategory: nil) else { return }
        app.searchDrinks(for: "Tysk")
        guard scrollToAddRow() else { return }
        XCTAssertEqual(addRow.elementType, .button)
        XCTAssertEqual(addRow.label, "Add “Tysk”…", "The row is read as its text, without the plus sign")
    }

    // MARK: - Helpers

    private var logAsHeader: XCUIElement { app.staticTexts["addDrink.section.logAs"] }
    private var addRow: XCUIElement { app.buttons["addDrink.addNamed"] }

    private func audit(_ screen: String, variant: String, line: UInt = #line) throws {
        try assertNoAuditIssues(in: app, types: .all, screen: screen, variant: variant,
                                exemptSystemControl: AuditSearchField.exemption, line: line)
    }

    /// False, after a recorded failure, when the screen is not reached, so that no other screen is
    /// audited in its place. `presetSearch` fills the field without starting a search.
    private func openAddDrink(
        contentSizeCategory: String?, appearance: XCUIDevice.Appearance = .light, presetSearch: String? = nil
    ) -> Bool {
        pinAppearance(appearance)
        app = XCUIApplication.dpMake()
        // The seed reads the first dataset argument only, so the value is replaced, not added.
        app.launchArguments += AuditLaunch
            .arguments(onboarding: false, contentSizeCategory: contentSizeCategory)
            .map { $0 == "multiday" ? "historysearch" : $0 }
        if let presetSearch { app.launchArguments += ["-dp_uitest_add_drink_search", presetSearch] }
        app.launch()
        app.buttons["Add Drink"].tapWhenHittable(timeout: 15)
        return isShown(app.navigationBars["Add Drink"])
    }

    private func showNoMatch(
        contentSizeCategory: String? = nil, appearance: XCUIDevice.Appearance = .light
    ) -> Bool {
        openAddDrink(contentSizeCategory: contentSizeCategory, appearance: appearance, presetSearch: Self.longPhrase)
            && isShown(logAsHeader)
    }

    private func showPartialMatch(
        _ phrase: String = "Tysk", contentSizeCategory: String? = nil, appearance: XCUIDevice.Appearance = .light
    ) -> Bool {
        openAddDrink(contentSizeCategory: contentSizeCategory, appearance: appearance, presetSearch: phrase)
            && scrollToAddRow()
    }

    private func showTypeChoice(
        contentSizeCategory: String? = nil, appearance: XCUIDevice.Appearance = .light
    ) -> Bool {
        guard openAddDrink(contentSizeCategory: contentSizeCategory, appearance: appearance) else { return false }
        app.searchDrinks(for: "Tysk")
        guard scrollToAddRow() else { return false }
        addRow.tapWhenHittable()
        return isShown(app.navigationBars["Drink Type"]) && isShown(logAsHeader)
    }

    private func scrollToAddRow() -> Bool {
        guard isShown(app.buttons["addDrink.historyRow"].firstMatch) else { return false }
        scrollTo(addRow)
        XCTAssertTrue(addRow.isHittable, "The Add row should be in view")
        return addRow.isHittable
    }

    private func isShown(_ element: XCUIElement) -> Bool {
        let exists = element.waitForExistence(timeout: 10)
        XCTAssertTrue(exists, "\(element) should be shown")
        return exists
    }

    private func scrollTo(_ element: XCUIElement) {
        for _ in 0..<6 where !(element.exists && element.isHittable) { app.swipeUp() }
    }
}
