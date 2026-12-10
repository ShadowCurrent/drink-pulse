import SwiftUI

/// One choice of a serving row: the stored value and the text that names it.
struct ServingOption<Value: Hashable>: Hashable {
    let value: Value
    let label: String
}

/// A serving row at accessibility sizes (13-13, V1): title over current value, opening
/// `ServingOptionList`. Its value ink is 7.18:1; the system `.navigationLink` picker row it
/// replaces has 3.99:1. The view-destination link also pushes in Edit Drink, under History's
/// UIKit navigation controller (`DrinkServingRowsUITests`).
///
/// The audit still reports `dynamicType` and `textClipped` on the title: it changes the text
/// size, and below the accessibility sizes `DrinkServingSection` swaps these rows for wheels.
struct ServingOptionRow<Value: Hashable>: View {
    let title: String
    let options: [ServingOption<Value>]
    @Binding var selection: Value

    private var currentLabel: String {
        options.first { $0.value == selection }?.label ?? ""
    }

    private var titleOverValue: AttributedString {
        var title = AttributedString(title + "\n")
        title.foregroundColor = .primary
        var value = AttributedString(currentLabel)
        value.foregroundColor = .dpSecondaryText
        return title + value
    }

    var body: some View {
        NavigationLink {
            ServingOptionList(title: title, options: options, selection: $selection)
        } label: {
            // One text, so the row has one node named by the title, as the system picker row
            // has; the value is the row's accessibility value.
            Text(titleOverValue)
                .font(.body)
                .accessibilityLabel(title)
        }
        .accessibilityLabel(title)
        .accessibilityValue(currentLabel)
    }
}

private struct RowPreviewHost: View {
    @State private var count = 1

    var body: some View {
        NavigationStack {
            Form {
                ServingOptionRow(
                    title: String(localized: "addDrink.amount"),
                    options: (1...10).map { ServingOption(value: $0, label: "\($0)×") },
                    selection: $count
                )
                .brandRowBackground()
            }
            .brandListBackground()
        }
    }
}

#Preview("AX5") { RowPreviewHost().dynamicTypeSize(.accessibility5) }
#Preview("AX5 dark") {
    RowPreviewHost().dynamicTypeSize(.accessibility5).preferredColorScheme(.dark)
}
