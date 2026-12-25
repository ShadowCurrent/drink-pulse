import SwiftUI
import SwiftData

/// Edit Drink, pushed inside History (plan 0047, D0047-8): Back, which asks when there are unsaved
/// changes (`UnsavedEditGuard`), one confirm action, Log Again and Delete Drink at the bottom of the form.
struct EditEventView: View {
    let event: ConsumptionEvent

    @Environment(\.historyNavigation) var navigation
    @Environment(\.modelContext) var modelContext
    @Environment(\.healthService) var healthService
    @Environment(\.accessibilityReduceMotion) var reduceMotion
    @Environment(\.drinkLogged) var drinkLogged
    @Query private var profiles: [UserProfile]

    @State var showDeleteConfirmation = false
    @FocusState private var isTyping: Bool
    /// The form's values when it was opened. State, because saving changes the event while the
    /// form is still on screen.
    @State private var baseline: DrinkFormValues

    @State var serving: EditDrinkServing
    @State var count: Int
    @State private var lowAlcohol = LowAlcoholToggle()
    @State var date: Date
    /// The calendar of the date picker, in the zone of the drink. The zone itself is never changed.
    @State private var dateCalendar: Calendar
    @State var customNameText: String
    @State var priceText: String
    /// The stored currency, or the one picked on this form; nil falls back to the profile
    /// currency. Derived, so returning from a pushed list never resets a pick (final review,
    /// Important 2).
    @State var chosenCurrency: String?
    @State var notesText: String

    init(event: ConsumptionEvent) {
        self.event = event

        let start = DrinkFormValues(
            category: event.category, volumeMl: event.volumeMl, abv: event.abv, lastNormalABV: nil,
            count: max(event.quantity, 1), date: event.consumptionDate,
            customName: event.customName ?? "", notes: event.notes ?? "",
            priceText: DrinkPrice.text(for: event.price),
            currency: event.priceCurrency, profileCurrency: CurrencyCatalog.defaultCode
        )
        _baseline       = State(initialValue: start)
        _serving        = State(initialValue: EditDrinkServing(event: event))
        _count          = State(initialValue: start.count)
        _date           = State(initialValue: start.date)
        _dateCalendar   = State(initialValue: Calendar.current.with(zone: event.timeZone(in: .current)))
        _customNameText = State(initialValue: start.customName)
        _priceText      = State(initialValue: start.priceText)
        _chosenCurrency = State(initialValue: start.currency)
        _notesText      = State(initialValue: start.notes)
    }

    // MARK: - Derived state

    private var abvStepPermille: Int { profiles.first.ifNotRemoved?.abvStepPermille ?? 5 }
    private var display: AlcoholDisplay { AlcoholDisplay(profile: profiles.first.ifNotRemoved) }
    var unitSystem: UnitSystem { profiles.first.ifNotRemoved?.unitSystem ?? .metric }

    private var profileCurrency: String { profiles.first.ifNotRemoved?.currency ?? CurrencyCatalog.defaultCode }

    var priceCurrency: String { chosenCurrency ?? profileCurrency }

    private var currencyBinding: Binding<String> {
        Binding(get: { priceCurrency }, set: { chosenCurrency = $0 })
    }

    /// Pushes the type list through the UIKit navigator and pops it on a tap. The pick is written
    /// through a binding to the form's state, not through a copy of this view.
    private func showTypeList() {
        let servingBinding = $serving
        let navigation = navigation
        navigation.push(.typeList(current: serving.category, onSelect: { tapped in
            if let newCategory = tapped { servingBinding.wrappedValue.changeType(to: newCategory) }
            navigation.pop()
        }))
    }

    var formValues: DrinkFormValues {
        DrinkFormValues(
            category: serving.category, volumeMl: serving.volumeMl, abv: serving.abv,
            lastNormalABV: lowAlcohol.lastNormalABV, count: count, date: date,
            customName: customNameText, notes: notesText, priceText: priceText,
            currency: chosenCurrency, profileCurrency: profileCurrency
        )
    }

    /// The opened values with the current profile currency, which the form follows too: a change
    /// of the profile is not a change of the drink.
    var startValues: DrinkFormValues {
        var values = baseline
        values.profileCurrency = profileCurrency
        return values
    }

    private var previewMassGrams: Double {
        DrinkMassCalculator.massGrams(
            volumeMl: serving.volumeMl, count: count, abv: serving.abv,
            density: display.density
        )
    }

    // MARK: - Body

    var body: some View {
        Form {
            Group {
                Section {
                    Button {
                        showTypeList()
                    } label: {
                        LabeledContent(String(localized: "editDrink.type")) {
                            HStack {
                                Text("\(serving.preset.icon) \(serving.preset.name)")
                                Image(systemName: "chevron.forward")
                                    .font(.footnote.weight(.semibold))
                                    .foregroundStyle(.tertiary)
                                    .accessibilityHidden(true)
                            }
                        }
                        .foregroundStyle(Color.primary)
                    }
                    .accessibilityIdentifier("editDrink.typeRow")
                } header: {
                    Text(String(localized: "editDrink.category")).foregroundStyle(Color.dpSecondaryText)
                }

                CustomNameSuggestionSection(customName: $customNameText)

                DrinkServingSection(
                    volumeMl: $serving.volumeMl,
                    abv: $serving.abv,
                    count: $count,
                    lowAlcohol: $lowAlcohol,
                    volumeOptions: serving.volumeOptions(in: unitSystem),
                    abvValues: serving.abvValues(stepPermille: abvStepPermille),
                    unitSystem: unitSystem,
                    defaultABV: serving.preset.defaultABV
                )
                // A type change swaps the wheels' option lists (13-11, D-08): diffing the old
                // UIPickerView rows against the new lists crashed in SwiftUI `DataSource.rows(in:)`
                // on Beer to Wine. A new identity per category builds fresh wheels instead.
                .id(serving.category)

                Section {
                    DatePicker(
                        String(localized: "addDrink.date"),
                        selection: $date,
                        in: ...Date(),
                        displayedComponents: [.date, .hourAndMinute]
                    )
                    .tint(Brand.selection)
                    .environment(\.calendar, dateCalendar)
                    .environment(\.timeZone, dateCalendar.timeZone)
                }

                EditNotesSection(notes: $notesText)

                PriceCurrencySection(priceText: $priceText, currencyCode: currencyBinding)

                Section {
                    PureAlcoholRow(grams: previewMassGrams, alcoholUnit: display.unit, guideline: display.guideline)
                }

                EditEventActionSections(
                    onLogAgain: logAgain,
                    onDelete: { showDeleteConfirmation = true }
                )
            }
            .brandRowBackground()
            // On the rows, not on the form: there, clearing it left the keyboard open (iOS 27.3).
            .focused($isTyping)
        }
        .brandListBackground()
        .scrollDismissesKeyboard(.interactively)
        .navigationTitle(String(localized: "editDrink.title"))
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .confirmationAction) {
                Button(role: .confirm) { save() }
                    .tint(Brand.accentFill)
                    .accessibilityIdentifier("drinkForm.confirm")
            }
        }
        .confirmationDialog(
            String(localized: "editDrink.deleteConfirm.title"),
            isPresented: $showDeleteConfirmation,
            titleVisibility: .visible
        ) {
            Button(String(localized: "editDrink.delete"), role: .destructive) { deleteEvent() }
                .accessibilityIdentifier("confirmDeleteButton")
        } message: {
            Text(String(localized: "editDrink.deleteConfirm.message"))
        }
        .modifier(UnsavedEditGuard(hasChanges: !formValues.isUnchanged(from: startValues), isTyping: $isTyping))
        .onChange(of: abvStepPermille) { _, step in serving.applyPrecision(stepPermille: step) }
    }
}

/// Log Again (with its footer) and Delete Drink at the bottom of Edit Drink. Context-menu
/// actions also live in the main interface (HIG Context menus).
private struct EditEventActionSections: View {
    let onLogAgain: () -> Void
    let onDelete: () -> Void

    var body: some View {
        Section {
            Button(String(localized: "action.duplicate"), action: onLogAgain)
                .accessibilityIdentifier("editDrink.logAgain")
        } footer: {
            Text(String(localized: "editDrink.logAgain.footer")).foregroundStyle(Color.dpSecondaryText)
        }

        Section {
            Button(String(localized: "editDrink.delete"), role: .destructive, action: onDelete)
                .accessibilityIdentifier("editDrink.delete")
        }
    }
}

#Preview("Light") {
    EditPreviewHost()
}

#Preview("Dark") {
    EditPreviewHost().preferredColorScheme(.dark)
}

#Preview("AX5") {
    EditPreviewHost().dynamicTypeSize(.accessibility5)
}

private struct EditPreviewHost: View {
    let container: ModelContainer
    let event: ConsumptionEvent

    init() {
        container = try! ModelContainer(
            for: ConsumptionEvent.self, DrinkTemplate.self, UserProfile.self,
            configurations: ModelConfiguration(isStoredInMemoryOnly: true)
        )
        container.mainContext.insert(UserProfile.preview)
        event = ConsumptionEvent(volumeMl: 330, abv: 0.06, category: .beer, icon: "🍺", customName: "Craft IPA")
        container.mainContext.insert(event)
    }

    var body: some View {
        NavigationStack { EditEventView(event: event) }
            .modelContainer(container)
    }
}
