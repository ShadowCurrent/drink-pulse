import SwiftUI

/// Stands in the Add Drink list when no type and no template is visible, and names the two ways to a drink.
struct AllHiddenHint: View {
    var body: some View {
        Section {
            Text(TemplateText.allHidden)
                .foregroundStyle(Color.dpSecondaryText)
                .accessibilityIdentifier("addDrink.allHidden")
        }
    }
}

#Preview {
    List { AllHiddenHint().brandRowBackground() }.brandListBackground()
}

#Preview("AX5") {
    List { AllHiddenHint().brandRowBackground() }.brandListBackground().dynamicTypeSize(.accessibility5)
}
