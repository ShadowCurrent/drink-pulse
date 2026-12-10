import XCTest

/// Owner decision D13-04 (2026-12-10, plan 13-12; replaces the provisional D0043-4): on the Settings
/// AX5 scrolling audit, `textClipped` on an issue that carries no element is recorded as a warning
/// and counted instead of failing. Nothing is clipped in the visible rows; the only cut text lies
/// under the tab bar glass and the navigation bar (V7 in 13-TRIAGE.md, `V7-sim-settings-ax5-page2.png`).
/// The picker labels and `dynamicType` are not exempt: every other finding still fails.
@MainActor
enum SettingsAuditExemptions {

    static func elementlessTextClipped(_ issue: XCUIAccessibilityAuditIssue) -> String? {
        guard issue.auditType == .textClipped, issue.element == nil else { return nil }
        return "D13-04 element-less textClipped on Settings at AX5"
    }
}
