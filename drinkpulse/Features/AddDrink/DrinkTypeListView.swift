import SwiftUI
import SwiftData

/// Add Drink step 1 (plan 0047): Recent drinks, then the types in family sections. The
/// search also lists matching past drinks from the whole history and offers to log its phrase as a
/// new drink (plan 0056).
struct DrinkTypeListView: View {
    let dismissSheet: DismissAction

    /// The 50 newest events are enough to find three distinct recent drinks (D0047-4).
    static var recentDescriptor: FetchDescriptor<ConsumptionEvent> {
        var descriptor = FetchDescriptor<ConsumptionEvent>(
            sortBy: [SortDescriptor(\.consumptionDate, order: .reverse)]
        )
        descriptor.fetchLimit = 50
        return descriptor
    }

    @Query(DrinkTypeListView.recentDescriptor) private var recentEvents: [ConsumptionEvent]
    @Query private var profiles: [UserProfile]
    @State var search = ""
    @Environment(AddDrinkDraft.self) private var draft: AddDrinkDraft?
    @State private var asksToDiscard = false

    private var unitSystem: UnitSystem { profiles.first.ifNotRemoved?.unitSystem ?? .metric }
    private var isSearching: Bool { !search.trimmingCharacters(in: .whitespaces).isEmpty }
    private var recent: [RecentDrink] { isSearching ? [] : RecentDrinks.make(from: recentEvents) }

    var body: some View {
        List {
            Group {
                if !recent.isEmpty {
                    Section {
                        ForEach(recent) { drink in
                            NavigationLink(value: AddDrinkRoute.recent(drink)) {
                                RecentDrinkRow(drink: drink, unitSystem: unitSystem)
                            }
                            .accessibilityIdentifier("addDrink.recentRow")
                        }
                    } header: {
                        Text(String(localized: "addDrink.recent"))
                            .foregroundStyle(Color.dpSecondaryText)
                            .accessibilityIdentifier("addDrink.section.recent")
                    }
                }
                if isSearching {
                    AddDrinkSearchResults(query: search, unitSystem: unitSystem)
                } else {
                    DrinkTypeSections(query: "") { preset in
                        NavigationLink(value: AddDrinkRoute.preset(preset.category)) {
                            DrinkTypeLabel(preset: preset)
                        }
                        .accessibilityIdentifier("addDrink.type.\(preset.category.rawValue)")
                    }
                }
            }
            .brandRowBackground()
        }
        .brandListBackground()
        .navigationTitle(String(localized: "addDrink.title"))
        .navigationBarTitleDisplayMode(.inline)
        .searchable(
            text: $search,
            placement: .navigationBarDrawer(displayMode: .always),
            prompt: String(localized: "addDrink.searchPrompt")
        )
        // The phrase can become a drink's name. Before `navigationDestination`, so that it does not
        // reach the fields of step 2.
        .autocorrectionDisabled()
        .navigationDestination(for: AddDrinkRoute.self) { route in
            switch route {
            case .preset(let category):
                DrinkDetailInputView(preset: .preset(for: category), source: .type, dismissSheet: dismissSheet)
            case .recent(let drink):
                DrinkDetailInputView(
                    preset: .preset(for: drink.category),
                    source: .pastDrink(DrinkPrefill(drink)),
                    dismissSheet: dismissSheet
                )
            case .template(let template):
                DrinkDetailInputView(
                    preset: .preset(for: template.category), source: .template(template), dismissSheet: dismissSheet)
            case .searchedName(let category, let name):
                DrinkDetailInputView(
                    preset: .preset(for: category), source: .searchedName(name), dismissSheet: dismissSheet)
            case .typeChoice(let name):
                DrinkTypeChoiceView(name: name)
            }
        }
        .toolbar {
            ToolbarItem(placement: .cancellationAction) {
                Button(role: .cancel) {
                    if draft?.hasChanges == true { asksToDiscard = true } else { dismissSheet() }
                }
                .confirmationDialog(
                    UnsavedChangesText.addTitle,
                    isPresented: $asksToDiscard,
                    titleVisibility: .visible
                ) {
                    Button(UnsavedChangesText.discard, role: .destructive) { dismissSheet() }
                } message: {
                    Text(UnsavedChangesText.addMessage)
                }
            }
        }
    }
}
