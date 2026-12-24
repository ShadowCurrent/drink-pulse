import SwiftUI
import SwiftData

/// Add Drink step 2: serving, name, time, notes and price for one preset, optionally pre-filled
/// from a past drink: a Recent row (plan 0047, D0047-4) or a history match.
struct DrinkDetailInputView: View {
    let preset: DrinkTypePreset
    let prefill: DrinkPrefill?
    let dismissSheet: DismissAction

    @Environment(\.modelContext) var modelContext
    @Environment(\.healthService) var healthService
    @Environment(\.accessibilityReduceMotion) var reduceMotion
    @Environment(\.drinkLogged) var drinkLogged

    /// Optional, because previews show this form without the sheet that owns the draft.
    @Environment(AddDrinkDraft.self) private var draft: AddDrinkDraft?
    /// The volume and strength the form opened with, which the wheels must offer.
    @State private var openedVolumeMl: Double?
    @State private var openedABV: Double?

    @Query private var profiles: [UserProfile]

    @State var volumeMl: Double
    @State var abvValue: Double
    @State var abvValues: [Double]
    @State var count = 1
    @State private var lowAlcohol = LowAlcoholToggle()
    @State var date = Date.now
    @State var customNameText: String
    @State var priceText = ""
    /// The currency the user picked on this form; until then the profile currency applies.
    /// Derived rather than seeded in `onAppear`, so the first render already shows the
    /// profile currency (seeding raced the price row's first render).
    @State var chosenCurrency: String?
    @State var notesText = ""
    /// `onAppear` runs again when a pushed `.navigationLink` picker pops back (accessibility
    /// sizes); the form is filled only on the first appearance, so that never overwrites a choice.
    @State private var didAppear = false

    init(preset: DrinkTypePreset, prefill: DrinkPrefill? = nil, dismissSheet: DismissAction) {
        self.preset = preset
        self.prefill = prefill
        self.dismissSheet = dismissSheet
        _volumeMl = State(initialValue: prefill?.volumeMl ?? preset.defaultVolumeMl)
        // The profile is not loaded yet, so this is the default 0.5 % grid; `onAppear` applies
        // the user's precision.
        _abvValue = State(initialValue: DrinkServingOptions.startingStrength(
            prefill: prefill?.abv, for: preset, stepPermille: 5))
        _abvValues = State(initialValue: DrinkServingOptions.abvValues(
            for: preset, stepPermille: 5, keeping: prefill?.abv))
        _customNameText = State(initialValue: prefill?.customName ?? "")
    }

    var abvStepPermille: Int { profiles.first.ifNotRemoved?.abvStepPermille ?? 5 }
    var unitSystem: UnitSystem { profiles.first.ifNotRemoved?.unitSystem ?? .metric }

    var volumeOptions: [DrinkTypePreset.VolumeOption] {
        DrinkServingOptions.volumeOptions(for: preset, in: unitSystem, keeping: prefill?.volumeMl ?? openedVolumeMl)
    }

    var keptABV: Double? { prefill?.abv ?? openedABV }

    var selectedVolumeMl: Double { volumeMl }
    var selectedABV: Double { abvValue }

    private var profileCurrency: String { profiles.first.ifNotRemoved?.currency ?? CurrencyCatalog.defaultCode }

    var priceCurrency: String { chosenCurrency ?? profileCurrency }

    private var currencyBinding: Binding<String> {
        Binding(get: { priceCurrency }, set: { chosenCurrency = $0 })
    }

    var display: AlcoholDisplay { AlcoholDisplay(profile: profiles.first.ifNotRemoved) }

    var formValues: DrinkFormValues {
        DrinkFormValues(
            category: preset.category, volumeMl: volumeMl, abv: abvValue,
            lastNormalABV: lowAlcohol.lastNormalABV, count: count, date: date,
            customName: customNameText, notes: notesText, priceText: priceText,
            currency: chosenCurrency, profileCurrency: profileCurrency
        )
    }

    /// Fills the form on its first appearance: the defaults for the user's settings or the past
    /// drink, with what the draft remembers.
    private func openForm() {
        let start = DrinkFormValues(
            category: preset.category,
            volumeMl: prefill?.volumeMl ?? preset.defaultVolumeMl(for: unitSystem),
            abv: DrinkServingOptions.startingStrength(
                prefill: prefill?.abv, for: preset, stepPermille: abvStepPermille),
            lastNormalABV: nil, count: 1, date: .now,
            customName: prefill?.customName ?? "", notes: "", priceText: "",
            currency: nil, profileCurrency: profileCurrency
        )
        let values = draft?.open(start, prefill: prefill) ?? start
        openedVolumeMl = values.volumeMl
        openedABV = values.abv
        volumeMl = values.volumeMl
        abvValue = values.abv
        abvValues = DrinkServingOptions.abvValues(
            for: preset, stepPermille: abvStepPermille, keeping: prefill?.abv ?? values.abv)
        lowAlcohol = LowAlcoholToggle(lastNormalABV: values.lastNormalABV)
        count = values.count
        date = values.date
        customNameText = values.customName
        notesText = values.notes
        priceText = values.priceText
        chosenCurrency = values.currency
    }

    var body: some View {
        Form {
            Group {
                CustomNameSuggestionSection(customName: $customNameText)

                DrinkServingSection(
                    volumeMl: $volumeMl,
                    abv: $abvValue,
                    count: $count,
                    lowAlcohol: $lowAlcohol,
                    volumeOptions: volumeOptions,
                    abvValues: abvValues,
                    unitSystem: unitSystem,
                    defaultABV: preset.defaultABV
                )

                Section {
                    DatePicker(
                        String(localized: "addDrink.date"),
                        selection: $date,
                        in: ...Date(),
                        displayedComponents: [.date, .hourAndMinute]
                    )
                    .tint(Brand.selection)
                }

                EditNotesSection(notes: $notesText)

                PriceCurrencySection(priceText: $priceText, currencyCode: currencyBinding)

                Section {
                    PureAlcoholRow(grams: previewMassGrams, alcoholUnit: display.unit, guideline: display.guideline)
                }
            }
            .brandRowBackground()
        }
        .brandListBackground()
        .scrollDismissesKeyboard(.interactively)
        .navigationTitle(preset.name)
        .navigationBarTitleDisplayMode(.inline)
        .onAppear {
            guard !didAppear else { return }
            didAppear = true
            openForm()
        }
        .blocksSwipeToClose(draft)
        .onChange(of: formValues) { _, values in
            draft?.update(values)
        }
        .onChange(of: abvStepPermille) { _, _ in syncAbvValues() }
        .onChange(of: unitSystem) { _, _ in resolveVolumeForUnit() }
        .toolbar {
            ToolbarItem(placement: .confirmationAction) {
                Button(role: .confirm) { save() }
                    .tint(Brand.accentFill)
                    .accessibilityIdentifier("drinkForm.confirm")
            }
        }
    }
}

#Preview("Light") {
    DetailPreviewHost()
        .modelContainer(
            for: [ConsumptionEvent.self, DrinkTemplate.self, UserProfile.self],
            inMemory: true
        )
}

#Preview("Recent prefill · AX5") {
    DetailPreviewHost(prefill: DrinkPrefill(volumeMl: 345, abv: 0.0537, customName: "House Red"))
        .dynamicTypeSize(.accessibility5)
        .modelContainer(
            for: [ConsumptionEvent.self, DrinkTemplate.self, UserProfile.self],
            inMemory: true
        )
}

private struct DetailPreviewHost: View {
    @Environment(\.dismiss) private var dismiss
    var prefill: DrinkPrefill?

    var body: some View {
        NavigationStack {
            DrinkDetailInputView(preset: .wine, prefill: prefill, dismissSheet: dismiss)
        }
    }
}
