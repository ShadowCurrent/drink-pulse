import SwiftUI

/// A template in Drink List: a tap on the text opens its form, the switch shows or hides it in Add
/// Drink. Two elements for VoiceOver too, so the switch names the template.
struct TemplateToggleRow: View {
    let template: TemplateValues
    let unitSystem: UnitSystem
    @Binding var isShown: Bool
    let onOpen: () -> Void

    var body: some View {
        HStack {
            Button(action: onOpen) {
                RecentDrinkRow(drink: RecentDrink(template), unitSystem: unitSystem)
                    .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
                    .contentShape(.rect)
            }
            // Without a style of its own the button would take the taps of the whole row.
            .buttonStyle(.plain)
            .accessibilityHint(TemplateText.editHint)
            .accessibilityIdentifier("drinkList.template")

            Toggle(isOn: $isShown) {
                Text(verbatim: "\(TemplateText.show), \(template.displayName)")
            }
            .labelsHidden()
            .accessibilityIdentifier("drinkList.template.switch")
        }
    }
}

private struct TemplateToggleRowPreview: View {
    @State private var isShown = true
    let template = TemplateValues(.previewWine)

    var body: some View {
        Form {
            TemplateToggleRow(template: template, unitSystem: .metric, isShown: $isShown) {}
                .brandRowBackground()
        }
        .brandListBackground()
    }
}

#Preview("Light") { TemplateToggleRowPreview() }
#Preview("Dark") { TemplateToggleRowPreview().preferredColorScheme(.dark) }
#Preview("AX5") { TemplateToggleRowPreview().dynamicTypeSize(.accessibility5) }
