import XCTest

/// Owner decision D57-A (2026-12-31, plan 0057): findings on the template screens that are recorded as a
/// warning and counted instead of failing. Each list belongs to one screen and holds the whole text and only
/// the audit types seen there. A finding without an element is never exempt here.
@MainActor
enum TemplatesAuditExemptions {
    typealias Exemption = (XCUIAccessibilityAuditIssue) -> String?

    static let drinkListFooter =
        "Hidden drinks don't appear in Add Drink. You can still find them with the search."

    /// "Show Templates" at the default size. `PreferencePicker` draws a picker there and a row at the
    /// accessibility sizes; with one of the two at every size this finding is gone (measured 2026-12-31).
    static let layoutPicker = exemption("picker and row swap", ["Show Templates": .dynamicType])

    /// The same at AX5, where the audit reports two types.
    static let layoutPickerAX5 = exemption(
        "picker and row swap", ["Show Templates": [.dynamicType, .textClipped]])

    /// Drink List with templates, light and dark. The footer has no finding on the list without templates,
    /// where it stands higher, nor at AX5.
    static let drinkList = exemption("Drink List", [
        "Show Templates": .dynamicType,
        drinkListFooter: .dynamicType,
    ])

    /// The top of the template form, light and dark. The same finding as `titlePushedOffScreen` in
    /// `EditDrinkAccessibilityAuditUITests` (plan 0054).
    static let form = exemption("template form", ["Low or No Alcohol": .dynamicType])

    /// The end of the template form, light and dark. At AX5 neither text has a finding.
    static func formEnd(bar: CGRect) -> Exemption {
        let texts = exemption("template form end", [
            "Low or No Alcohol": .dynamicType,
            "Price and notes are filled in every time you log this drink.": [.dynamicType, .textClipped],
        ])
        return { texts($0) ?? iconUnderTheBar($0, bar: bar) }
    }

    /// The switch of Add Drink step 2, light and dark. Without the sections above it the same switch and
    /// footers have no finding (measured in light only), nor have they at AX5.
    static let saveAsTemplate = exemption("Save as Template", [
        "Save as Template": [.dynamicType, .textClipped],
        "Saves this drink to My Templates too. Price and notes are not included.": [.dynamicType, .textClipped],
        "Enter a name to save this drink as a template.": [.dynamicType, .textClipped],
    ])

    /// `contrast` on the Icon row, only while it lies fully under the glass navigation bar.
    private static func iconUnderTheBar(_ issue: XCUIAccessibilityAuditIssue, bar: CGRect) -> String? {
        guard issue.auditType == .contrast, let element = issue.element,
              AccessibilityAuditKey.elementKey(for: element) == "Icon", element.frame.maxY <= bar.maxY
        else { return nil }
        return "D57-A Icon row under the navigation bar"
    }

    private static func exemption(_ reason: String, _ texts: [String: XCUIAccessibilityAuditType]) -> Exemption {
        { issue in
            guard let element = issue.element,
                  let types = texts[AccessibilityAuditKey.elementKey(for: element)], types.contains(issue.auditType)
            else { return nil }
            return "D57-A \(reason)"
        }
    }
}
