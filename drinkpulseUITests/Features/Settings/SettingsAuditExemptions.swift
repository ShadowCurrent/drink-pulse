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

    /// Owner decision D13-07 (2026-12-11, phase 13 UAT): an intermittent `dynamicType` on the
    /// `Strength Step` picker label at the default size, recorded as a warning and counted instead of
    /// failing. The audit passed and failed in isolation on unchanged code (2 of 3 isolated runs green
    /// on 2026-12-11); the lead is a frame read while the audit changes the text size. Only this type
    /// on this key is exempt: every other finding, including `dynamicType` on any other picker label,
    /// still fails.
    static func strengthStepDynamicTypeFlake(_ issue: XCUIAccessibilityAuditIssue) -> String? {
        guard issue.auditType == .dynamicType,
              AccessibilityAuditKey.elementKey(for: issue.element) == "Strength Step"
        else { return nil }
        return "D13-07 intermittent dynamicType on Strength Step"
    }
}
