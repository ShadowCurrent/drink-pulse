import SwiftUI

/// A label with its value: side by side, or the value under the label at accessibility sizes.
/// One accessibility element: label, then value.
struct RecoveredValueRow: View {
    let title: String
    let value: String
    var spokenValue: String?
    var isEmphasized = false
    let identifier: String

    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    var body: some View {
        // One pair of texts in both layouts, so a change of the text size keeps their identity.
        layout {
            Text(title)
            styledValue.frame(maxWidth: .infinity, alignment: isStacked ? .leading : .trailing)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(title)
        .accessibilityValue(spokenValue ?? value)
        .accessibilityIdentifier(identifier)
    }

    private var isStacked: Bool { dynamicTypeSize.isAccessibilitySize }

    private var layout: AnyLayout {
        isStacked ? AnyLayout(VStackLayout(alignment: .leading, spacing: 4)) : AnyLayout(HStackLayout(spacing: 8))
    }

    private var styledValue: some View {
        Text(value)
            .font(isEmphasized ? .headline : .body)
            .monospacedDigit()
            .foregroundStyle(isEmphasized ? Color.primary : Color.dpSecondaryText)
            .multilineTextAlignment(isStacked ? .leading : .trailing)
    }
}

extension RecoveredValueRow {
    init(_ title: String, count: Int, isEmphasized: Bool = false, identifier: String) {
        self.init(title: title, value: count.formatted(), isEmphasized: isEmphasized, identifier: identifier)
    }
}

#Preview {
    Form {
        RecoveredValueRow("New Drinks", count: 12_345, isEmphasized: true, identifier: "new")
        RecoveredValueRow(title: "Dates", value: "3 Mar 2024 – 9 Nov 2026", identifier: "dates")
    }
}

#Preview("AX5") {
    Form {
        RecoveredValueRow("New Drinks", count: 12_345, isEmphasized: true, identifier: "new")
        RecoveredValueRow(title: "Dates", value: "3 Mar 2024 – 9 Nov 2026", identifier: "dates")
    }
    .dynamicTypeSize(.accessibility5)
}
