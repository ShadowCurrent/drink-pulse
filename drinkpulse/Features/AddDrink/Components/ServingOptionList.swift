import SwiftUI

/// The options of one `ServingOptionRow`, with a checkmark on the current one (HIG Lists and
/// tables). A tap picks the option and closes the list, as the system picker list does.
struct ServingOptionList<Value: Hashable>: View {
    let title: String
    let options: [ServingOption<Value>]
    @Binding var selection: Value

    @Environment(\.dismiss) private var dismiss

    var body: some View {
        List {
            ForEach(options, id: \.value) { option in
                row(option)
            }
            .brandRowBackground()
        }
        .brandListBackground()
        .navigationTitle(title)
        .navigationBarTitleDisplayMode(.inline)
    }

    private func row(_ option: ServingOption<Value>) -> some View {
        let isSelected = option.value == selection
        return Button {
            selection = option.value
            dismiss()
        } label: {
            HStack {
                Text(option.label).foregroundStyle(Color.primary)
                Spacer()
                if isSelected {
                    Image(systemName: "checkmark")
                        .foregroundStyle(Color.accentColor)
                        .accessibilityHidden(true)
                }
            }
        }
        .accessibilityLabel(option.label)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }
}

private struct ListPreviewHost: View {
    @State private var count = 2

    var body: some View {
        NavigationStack {
            ServingOptionList(
                title: String(localized: "addDrink.amount"),
                options: (1...10).map { ServingOption(value: $0, label: "\($0)×") },
                selection: $count
            )
        }
    }
}

#Preview("AX5") { ListPreviewHost().dynamicTypeSize(.accessibility5) }
#Preview("AX5 dark") {
    ListPreviewHost().dynamicTypeSize(.accessibility5).preferredColorScheme(.dark)
}
