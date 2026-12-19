import XCTest

/// Accessibility audit of the History list with a 0 % row and its capsule (plan 0054), with the same
/// exemptions as the list tests of `HistoryAccessibilityAuditUITests`. At standard sizes the dataset is long enough to keep the
/// end-of-list footer off the first screen: rows that grow during the audit push it away, and the audit then
/// reports it as `dynamicType` although it uses a system text style.
@MainActor
final class HistoryLowAlcoholAuditUITests: XCTestCase {

    override func setUpWithError() throws {
        continueAfterFailure = true
    }

    func test_zeroPercentRow_standard_hasNoAuditIssues() throws {
        try audit(appearance: .light, contentSizeCategory: nil, variant: "standard")
    }

    func test_zeroPercentRow_dark_hasNoAuditIssues() throws {
        try audit(appearance: .dark, contentSizeCategory: nil, variant: "dark")
    }

    func test_zeroPercentRow_ax5_hasNoAuditIssues() throws {
        try audit(appearance: .light, contentSizeCategory: AuditLaunch.ax5Category, variant: "ax5")
    }

    private func audit(appearance: XCUIDevice.Appearance, contentSizeCategory: String?, variant: String) throws {
        pinAppearance(appearance)
        let app = XCUIApplication.dpMake()
        // At AX5 only the first row fits on the screen, so the 0 % drink has to be the newest one.
        let dataset = contentSizeCategory == nil ? "yourdrinkshistory" : "alcoholfreedrinks"
        app.launchArguments += AuditLaunch.arguments(onboarding: false, contentSizeCategory: contentSizeCategory)
            .map { $0 == "multiday" ? dataset : $0 }
        app.launch()
        let tab = app.dpTab("History")
        XCTAssertTrue(tab.waitForExistence(timeout: 15))
        tab.tap()
        let row = app.buttons["history.row.zero"]
        XCTAssertTrue(row.waitForExistence(timeout: 10), "The seeded 0 % row should be shown")
        // The capsule is not spoken: the row says the strength once.
        XCTAssertEqual(row.label.components(separatedBy: "0.0 percent").count, 2, "Got '\(row.label)'")
        attachScreenshot(of: app, named: "History low alcohol \(variant)")
        try assertNoAuditIssues(in: app, types: .all, screen: "History low alcohol", variant: variant,
                                exemptElementKeys: contentSizeCategory == nil ? [] : AuditBarControls.keys,
                                ignoreTabBarOccludedContent: true, ignoreTabBarElementlessContrast: true,
                                exemptSystemControl: HistoryAuditSystemControls.exemption(in: app))
    }

    private func attachScreenshot(of app: XCUIApplication, named name: String) {
        let attachment = XCTAttachment(screenshot: app.screenshot())
        attachment.name = name
        attachment.lifetime = .keepAlways
        add(attachment)
    }
}
