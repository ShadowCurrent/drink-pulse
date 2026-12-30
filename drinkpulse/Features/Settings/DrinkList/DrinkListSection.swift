import SwiftUI
import SwiftData

/// The row in Settings that opens Drink List. It does not need a profile, because templates do not.
struct DrinkListSection: View {
    var body: some View {
        Section {
            NavigationLink(TemplateText.drinkListTitle) { DrinkListView() }
                .accessibilityIdentifier("settings.drinkList")
        }
    }
}

#Preview {
    NavigationStack { Form { DrinkListSection().brandRowBackground() }.brandListBackground() }
        .modelContainer(for: [ConsumptionEvent.self, DrinkTemplate.self, UserProfile.self], inMemory: true)
}
