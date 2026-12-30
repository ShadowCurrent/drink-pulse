import SwiftUI
import SwiftData

/// Add Drink step 1 (plan 0047): Recent drinks, the user's templates and the types in family
/// sections, without what the user has hidden (plan 0057). The search finds everything, also past
/// drinks from the whole history, and offers to log its phrase as a new drink (plan 0056).
struct DrinkTypeListView: View {
    let dismissSheet: DismissAction

    /// How far back Recent looks for its three drinks (D0047-4). When most of the 50 newest events equal
    /// a visible template, which Recent leaves out, it shows fewer or none.
    static var recentDescriptor: FetchDescriptor<ConsumptionEvent> {
        var descriptor = FetchDescriptor<ConsumptionEvent>(
            sortBy: [SortDescriptor(\.consumptionDate, order: .reverse)]
        )
        descriptor.fetchLimit = 50
        return descriptor
    }

    @Query(DrinkTypeListView.recentDescriptor) private var recentEvents: [ConsumptionEvent]
    @Query private var profiles: [UserProfile]
    /// All of them, filtered in memory: the search needs the hidden ones too.
    @Query private var templates: [DrinkTemplate]
    @State var search = ""
    @Environment(AddDrinkDraft.self) private var draft: AddDrinkDraft?
    @State private var asksToDiscard = false

    private var unitSystem: UnitSystem { profiles.first.ifNotRemoved?.unitSystem ?? .metric }
    private var isSearching: Bool { !search.trimmingCharacters(in: .whitespaces).isEmpty }

    var body: some View {
        List {
            Group {
                if isSearching {
                    AddDrinkSearchResults(
                        query: search, unitSystem: unitSystem, templates: TemplateValues.all(templates))
                } else {
                    // Built here and passed on, so that one update of this view builds it once.
                    AddDrinkListSections(
                        content: .make(
                            events: recentEvents,
                            templates: TemplateValues.all(templates),
                            settings: DrinkListSettings(profile: profiles.first)
                        ),
                        unitSystem: unitSystem
                    )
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
