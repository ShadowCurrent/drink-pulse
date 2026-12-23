import XCTest

/// Plan 15-04 Task 3: every audit type on Today with the card, on the list and on the summary with
/// the question about Apple Health.
extension RecoveredCardUITests {

    func test_recoveredCardAndList_accessibilityAudit() throws {
        try auditScreens(variant: "standard")
    }

    func test_recoveredCardAndList_accessibilityAudit_dark() throws {
        try auditScreens(variant: "dark", appearance: .dark)
    }

    func test_recoveredCardAndList_accessibilityAudit_ax5() throws {
        try auditScreens(variant: "ax5", contentSizeCategory: AuditLaunch.ax5Category)
    }

    private func auditScreens(
        variant: String, appearance: XCUIDevice.Appearance = .light, contentSizeCategory: String? = nil
    ) throws {
        pinAppearance(appearance)
        var arguments = ["-dp_color_scheme", "system", "-dp_health_write_enabled", "YES"]
        if let contentSizeCategory { arguments += ["-UIPreferredContentSizeCategoryName", contentSizeCategory] }
        launch(.several, extraArguments: arguments)
        let isDark = appearance == .dark
        let barControls = contentSizeCategory == nil ? [] : AuditBarControls.keys

        let card = app.buttons["today.recoveredData"]
        XCTAssertTrue(card.waitForExistence(timeout: 15), "Today shows the card")
        // Report every issue of every screen, not only the first one.
        continueAfterFailure = true
        try assertNoAuditIssues(
            in: app, types: .all, screen: "Today with the card", variant: variant,
            exemptElementKeys: barControls, ignoreTabBarOccludedContent: true,
            exemptSystemControl: { isDark ? Self.accentInDark($0, labels: ["Recovered Data"]) : nil }
        )
        card.tap()

        let row = app.buttons.matching(identifier: "recovered.list.copy").firstMatch
        XCTAssertTrue(row.waitForExistence(timeout: 5), "The card opens the list")
        try assertNoAuditIssues(
            in: app, types: .all, screen: "Recovered list", variant: variant, exemptElementKeys: barControls
        )
        row.tap()

        scrolledTo("recovered.restore").tap()
        XCTAssertEqual(value("recovered.added"), "3")
        scrolledTo("recovered.health.notNow")
        let auditSummary = {
            try self.assertNoAuditIssues(
                in: self.app, types: .all, screen: "Summary with the Health question", variant: variant,
                exemptElementKeys: barControls,
                exemptSystemControl: {
                    isDark ? Self.accentInDark($0, labels: ["Add to Apple Health", "Not Now"], allowsNoElement: true) : nil
                }
            )
        }
        if contentSizeCategory == nil {
            try expectLeavingTextFindings(auditSummary)
        } else {
            try auditSummary()
        }
    }

    /// 15-UI-SPEC "Known app-wide limitation" (owner, 2026-12-22): accent text in Dark. The audit reports
    /// one such pair without an element on the summary, as on the screen of 15-03.
    private static func accentInDark(
        _ issue: XCUIAccessibilityAuditIssue, labels: Set<String>, allowsNoElement: Bool = false
    ) -> String? {
        guard issue.auditType == .contrast, issue.element.map({ labels.contains($0.label) }) ?? allowsNoElement
        else { return nil }
        return "15-UI-SPEC known limitation: accent in Dark"
    }

    /// The same open question as in `RecoveredDataUITests+Audit` (15-03 deferred item): rows that leave the
    /// viewport when the audit enlarges the text are said not to scale. They do scale, and at AX5 there is
    /// no finding. An expected failure and not an exemption. Strict: remove it when it is gone.
    private func expectLeavingTextFindings(_ run: () throws -> Void) throws {
        let elements = [
            "Add the restored drinks to Apple Health?", "recovered.health.add", "recovered.health.notNow",
            "Exported files contain your health data",
        ]
        try XCTExpectFailure(
            "Texts that leave the viewport report dynamicType (15-03 deferred item)", strict: true, failingBlock: run
        ) { issue in
            elements.contains { issue.compactDescription.contains("type=dynamicType element=\($0)") }
        }
    }
}
