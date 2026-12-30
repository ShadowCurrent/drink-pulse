import SwiftUI

/// The switch at the end of step 2 that saves the drink as a template too. A template needs a name, so
/// without one the switch is off and disabled, and the footer says why.
struct SaveAsTemplateSection: View {
    @Binding var isOn: Bool
    let hasName: Bool

    /// Off without a name, but remembered, so that replacing the name does not lose the choice.
    private var shownIsOn: Binding<Bool> {
        Binding(get: { isOn && hasName }, set: { isOn = $0 })
    }

    var body: some View {
        Section {
            Toggle(TemplateText.saveAction, isOn: shownIsOn)
                .disabled(!hasName)
                .accessibilityIdentifier("drinkForm.saveAsTemplate")
        } footer: {
            Text(hasName ? TemplateText.switchFooter : TemplateText.switchNeedsName)
                .foregroundStyle(Color.dpSecondaryText)
        }
    }
}

private struct SaveAsTemplatePreview: View {
    @State private var isOn = true

    var body: some View {
        Form {
            Group {
                SaveAsTemplateSection(isOn: $isOn, hasName: true)
                SaveAsTemplateSection(isOn: $isOn, hasName: false)
            }
            .brandRowBackground()
        }
        .brandListBackground()
    }
}

#Preview("Light") { SaveAsTemplatePreview() }
#Preview("Dark") { SaveAsTemplatePreview().preferredColorScheme(.dark) }
#Preview("AX5") { SaveAsTemplatePreview().dynamicTypeSize(.accessibility5) }
