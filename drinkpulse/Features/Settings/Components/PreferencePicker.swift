import SwiftUI

/// One Preferences choice: the Form default picker (menu) at standard sizes, and the app's own
/// `ServingOptionRow` with its pushed list at accessibility sizes, where the menu button clips a
/// wrapped value (brief C016, plan 0043 D0043-4). Not a `.navigationLink` picker: the list it
/// pushes keeps the system grey colours (owner decision 2026-12-16, as in `GuidelineSection`).
/// At standard sizes the audit reports `dynamicType` on the labels, with an explicit `.menu` and with the
/// automatic style, although they scale (owner decisions D13-07, D57-A and D57-B exempt it).
struct PreferencePicker<Value: Hashable>: View {
    let title: String
    let options: [ServingOption<Value>]
    @Binding var selection: Value

    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        if typeSize.isAccessibilitySize {
            ServingOptionRow(title: title, options: options, selection: $selection)
        } else {
            Picker(title, selection: $selection) {
                ForEach(options, id: \.value) { Text($0.label).tag($0.value) }
            }
        }
    }
}

private struct PreferencePickerPreview: View {
    @State private var unit = AlcoholUnit.grams

    var body: some View {
        NavigationStack {
            Form {
                PreferencePicker(
                    title: String(localized: "settings.alcoholUnit"),
                    options: AlcoholUnit.allCases.map { ServingOption(value: $0, label: $0.displayName) },
                    selection: $unit
                )
                .brandRowBackground()
            }
            .brandListBackground()
        }
    }
}

#Preview("Light") { PreferencePickerPreview() }
#Preview("Dark") { PreferencePickerPreview().preferredColorScheme(.dark) }
#Preview("AX5") { PreferencePickerPreview().dynamicTypeSize(.accessibility5) }
#Preview("AX5 dark") {
    PreferencePickerPreview().dynamicTypeSize(.accessibility5).preferredColorScheme(.dark)
}
