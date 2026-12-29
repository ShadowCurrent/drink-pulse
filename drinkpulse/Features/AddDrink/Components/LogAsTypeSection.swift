import SwiftUI

/// All drink types in one section, in the order of the normal list. Each opens step 2 with `name`
/// filled in.
struct LogAsTypeSection: View {
    let name: String

    var body: some View {
        Section {
            ForEach(DrinkTypeGroup.allCases.flatMap(\.presets)) { preset in
                NavigationLink(value: AddDrinkRoute.searchedName(preset.category, name: name)) {
                    DrinkTypeLabel(preset: preset)
                }
                .accessibilityIdentifier("addDrink.type.\(preset.category.rawValue)")
            }
        } header: {
            Text(AddDrinkText.logAs(name))
                .foregroundStyle(Color.dpSecondaryText)
                .accessibilityIdentifier("addDrink.section.logAs")
        }
    }
}

#Preview {
    NavigationStack {
        List { LogAsTypeSection(name: "Żywiec").brandRowBackground() }
            .brandListBackground()
    }
}
