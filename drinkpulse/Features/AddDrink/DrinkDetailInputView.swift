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
    /// sizes); the defaults are applied only on the first appearance so they never overwrite a
    /// choice or a prefill.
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

    var abvStepPermille: Int { profiles.first?.abvPrecisionPermille ?? 5 }
    var unitSystem: UnitSystem { profiles.first?.unitSystem ?? .metric }

    var volumeOptions: [DrinkTypePreset.VolumeOption] {
        DrinkServingOptions.volumeOptions(for: preset, in: unitSystem, keeping: prefill?.volumeMl)
    }

    var selectedVolumeMl: Double { volumeMl }
    var selectedABV: Double { abvValue }

    var priceCurrency: String {
        chosenCurrency ?? profiles.first?.currency ?? CurrencyCatalog.defaultCode
    }

    private var currencyBinding: Binding<String> {
        Binding(get: { priceCurrency }, set: { chosenCurrency = $0 })
    }

    var alcoholUnit: AlcoholUnit { profiles.first?.alcoholUnit ?? .standardDrinks }
    var guideline: GuidelineChoice { profiles.first?.guidelineChoice ?? .who }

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
                }

                EditNotesSection(notes: $notesText)

                PriceCurrencySection(priceText: $priceText, currencyCode: currencyBinding)

                Section {
                    PureAlcoholRow(grams: previewMassGrams, alcoholUnit: alcoholUnit, guideline: guideline)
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
            abvValues = DrinkServingOptions.abvValues(
                for: preset, stepPermille: abvStepPermille, keeping: prefill?.abv)
            abvValue = DrinkServingOptions.startingStrength(
                prefill: prefill?.abv, for: preset, stepPermille: abvStepPermille)
            if prefill == nil {
                volumeMl = preset.defaultVolumeMl(for: unitSystem)
            }
        }
        .onChange(of: abvStepPermille) { _, _ in syncAbvValues() }
        .onChange(of: unitSystem) { _, _ in resolveVolumeForUnit() }
        .toolbar {
            ToolbarItem(placement: .confirmationAction) {
                Button(role: .confirm) { save() }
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
