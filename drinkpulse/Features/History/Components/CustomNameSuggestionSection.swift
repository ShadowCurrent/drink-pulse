import SwiftUI
import SwiftData

/// The name field with the names of earlier drinks as suggestions, shared by Add Drink, Edit Drink and
/// the template form, which has its own title and placeholder.
struct CustomNameSuggestionSection: View {
    @Binding var customName: String
    var title = String(localized: "editDrink.customName")
    var placeholder = String(localized: "editDrink.customNamePlaceholder")
    var fieldIdentifier: String?

    @Query(filter: #Predicate<ConsumptionEvent> { $0.customName != nil })
    private var eventsWithCustomName: [ConsumptionEvent]

    @FocusState private var isFieldFocused: Bool
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    private var suggestions: [String] {
        let names = eventsWithCustomName.compactMap(\.customName)
        return CustomNameSuggestionFilter.suggestions(for: customName, in: names)
    }

    var body: some View {
        Section {
            nameField
                .autocorrectionDisabled()
                .submitLabel(.done)
                .focused($isFieldFocused)
                .keyboardDismissButton($isFieldFocused)
                .accessibilityLabel(title)
                .accessibilityIdentifier(fieldIdentifier ?? "", isEnabled: fieldIdentifier != nil)

            if isFieldFocused && !suggestions.isEmpty {
                ForEach(suggestions, id: \.self) { suggestion in
                    Button {
                        customName = suggestion
                        isFieldFocused = false
                    } label: {
                        Label(suggestion, systemImage: "clock.arrow.circlepath")
                    }
                    .accessibilityLabel(
                        Text("\(String(localized: "editDrink.customNameSuggestion")): \(suggestion)")
                    )
                }
            }
        } header: {
            // Contrast-safe ink on the Frost tint (plan 0043: system grey is 3.2:1).
            Text(title).foregroundStyle(Color.dpSecondaryText)
        }
    }

    /// A vertical-axis field wraps its placeholder at accessibility sizes; regular sizes keep
    /// the single-line field.
    @ViewBuilder
    private var nameField: some View {
        if dynamicTypeSize.isAccessibilitySize {
            TextField(placeholder, text: $customName, axis: .vertical)
        } else {
            TextField(placeholder, text: $customName)
        }
    }
}

#Preview {
    @Previewable @State var customName = "Craft"

    let config = ModelConfiguration(isStoredInMemoryOnly: true)
    let container = try! ModelContainer(
        for: ConsumptionEvent.self, DrinkTemplate.self, UserProfile.self,
        configurations: config
    )
    container.mainContext.insert(
        ConsumptionEvent(volumeMl: 330, abv: 0.06, category: .beer, icon: "🍺", customName: "Craft IPA")
    )
    container.mainContext.insert(
        ConsumptionEvent(volumeMl: 175, abv: 0.12, category: .wine, icon: "🍷", customName: "Sunday Brunch Cava")
    )

    return Form {
        CustomNameSuggestionSection(customName: $customName)
    }
    .modelContainer(container)
}
