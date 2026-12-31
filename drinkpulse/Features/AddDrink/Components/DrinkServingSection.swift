import SwiftUI

/// Volume, strength and count, shared by Add Drink step 2 and Edit Drink (plan 0047), with the
/// "Low or No Alcohol" capsules and the caption that says how such a drink counts (plan 0054). The
/// template form uses it without the count (plan 0057).
///
/// Three `.wheel` pickers side by side (SwiftUI has no multi-component picker). At
/// accessibility sizes the wheels cannot show their values, so `ServingOptionRow`s with visible
/// labels take their place (13-13, V1).
struct DrinkServingSection: View {
    @Binding var volumeMl: Double
    @Binding var abv: Double
    /// `nil` leaves the count out.
    let count: Binding<Int>?
    /// Edit Drink adds the stored count, which can be larger than the offered ones.
    var countOptions = DrinkServingOptions.counts()
    /// Owned by the form: `.id(serving.category)` rebuilds this section on a type change.
    @Binding var lowAlcohol: LowAlcoholToggle
    let volumeOptions: [DrinkTypePreset.VolumeOption]
    let abvValues: [Double]
    let unitSystem: UnitSystem
    /// The strength after turning a capsule off when there is no earlier one.
    let defaultABV: Double

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @ScaledMetric(relativeTo: .callout) private var wheelHeight: Double = 160
    @ScaledMetric(relativeTo: .callout) private var strengthWidth: Double = 88
    @ScaledMetric(relativeTo: .callout) private var countWidth: Double = 60

    var body: some View {
        Section {
            if dynamicTypeSize.isAccessibilitySize {
                servingRows
            } else {
                HStack(spacing: 0) {
                    volumePicker.frame(maxWidth: .infinity)
                    strengthPicker.frame(width: strengthWidth)
                    if let count { countPicker(count).frame(width: countWidth) }
                }
                .pickerStyle(.wheel)
                .labelsHidden()
                .frame(height: wheelHeight)
            }
            LowAlcoholRow(selection: LowAlcoholChoice(abv: abv)) { choice in
                setStrength(lowAlcohol.strength(
                    tapping: choice, current: abv, values: abvValues, defaultABV: defaultABV))
            }
        } header: {
            if dynamicTypeSize.isAccessibilitySize {
                Text(String(localized: "addDrink.serving")).foregroundStyle(Color.dpSecondaryText)
            } else {
                // Column titles for the wheels, which hide their own labels. A title keeps one
                // line and may overhang its narrow column ("Amount" over the 60 pt count wheel).
                HStack(spacing: 0) {
                    Text(String(localized: "addDrink.volume")).frame(maxWidth: .infinity)
                    Text(String(localized: "addDrink.strength")).fixedSize()
                        .frame(width: strengthWidth)
                    if count != nil {
                        Text(String(localized: "addDrink.amount")).fixedSize()
                            .frame(width: countWidth)
                    }
                }
                // Contrast-safe ink on the Frost tint (plan 0043: system grey is 3.2:1).
                .foregroundStyle(Color.dpSecondaryText)
            }
        } footer: {
            // One text for both captions, so a change between them fades in place.
            if let caption = LowAlcoholToggle.caption(abv: abv) {
                Text(caption)
                    .foregroundStyle(Color.dpSecondaryText)
                    .contentTransition(.opacity)
            }
        }
        .brandRowBackground()
    }

    private var strength: Binding<Double> {
        Binding(get: { abv }, set: { setStrength($0) })
    }

    /// Every strength the user picks, from the wheel or a capsule. Animated only when another
    /// capsule (or none) comes on, so turning the wheel between other strengths stays plain.
    private func setStrength(_ new: Double) {
        lowAlcohol.record(abv)
        if LowAlcoholChoice(abv: new) == LowAlcoholChoice(abv: abv) {
            abv = new
        } else {
            withMotion(reduceMotion: reduceMotion) { abv = new }
        }
    }

    @ViewBuilder
    private var servingRows: some View {
        ServingOptionRow(
            title: String(localized: "addDrink.volume"),
            options: volumeOptions.map { ServingOption(value: $0.volumeMl, label: $0.label(in: unitSystem)) },
            selection: $volumeMl
        )
        ServingOptionRow(
            title: String(localized: "addDrink.strength"),
            options: abvValues.map { ServingOption(value: $0, label: AlcoholStrength.label($0)) },
            selection: strength
        )
        if let count {
            ServingOptionRow(
                title: String(localized: "addDrink.amount"),
                options: countOptions.map { ServingOption(value: $0, label: Self.countLabel($0)) },
                selection: count
            )
        }
    }

    private static func countLabel(_ count: Int) -> String { "\(count)×" }

    // Wheel rows do not inherit the container font, so each row sets `.callout`.
    private var volumePicker: some View {
        Picker(String(localized: "addDrink.volume"), selection: $volumeMl) {
            ForEach(volumeOptions, id: \.volumeMl) { item in
                Text(item.label(in: unitSystem)).font(.callout).tag(item.volumeMl)
            }
        }
    }

    private var strengthPicker: some View {
        Picker(String(localized: "addDrink.strength"), selection: strength) {
            ForEach(abvValues, id: \.self) { value in
                // An imported strength can have more decimals than the column fits ("5.333333%").
                Text(AlcoholStrength.label(value)).font(.callout).lineLimit(1).minimumScaleFactor(0.6)
                    .tag(value)
            }
        }
    }

    private func countPicker(_ count: Binding<Int>) -> some View {
        Picker(String(localized: "addDrink.amount"), selection: count) {
            ForEach(countOptions, id: \.self) { n in
                // An imported count can be wider than the column ("1000×").
                Text(Self.countLabel(n)).font(.callout).lineLimit(1).minimumScaleFactor(0.6).tag(n)
            }
        }
    }
}

private struct ServingPreviewHost: View {
    @State var volumeMl = 500.0
    @State var abv = 0.05
    @State var count = 1
    var showsCount = true
    @State private var lowAlcohol = LowAlcoholToggle()

    var body: some View {
        NavigationStack {
            Form {
                DrinkServingSection(
                    volumeMl: $volumeMl, abv: $abv, count: showsCount ? $count : nil,
                    countOptions: DrinkServingOptions.counts(keeping: count), lowAlcohol: $lowAlcohol,
                    volumeOptions: DrinkServingOptions.volumeOptions(
                        for: .beer, in: .metric, keeping: volumeMl),
                    abvValues: DrinkServingOptions.abvValues(for: .beer, stepPermille: 5, keeping: abv),
                    unitSystem: .metric,
                    defaultABV: DrinkTypePreset.beer.defaultABV
                )
            }
            .brandListBackground()
        }
    }
}

#Preview("Light") { ServingPreviewHost() }
#Preview("Dark") { ServingPreviewHost().preferredColorScheme(.dark) }
#Preview("AX5") { ServingPreviewHost().dynamicTypeSize(.accessibility5) }
#Preview("Kept volume and strength") { ServingPreviewHost(volumeMl: 345, abv: 0.05333333333) }
#Preview("Kept count") { ServingPreviewHost(count: 1000) }
#Preview("Without count") { ServingPreviewHost(showsCount: false) }
#Preview("0.0%") { ServingPreviewHost(abv: 0) }
#Preview("Up to 0.5% · Dark") { ServingPreviewHost(abv: 0.005).preferredColorScheme(.dark) }
#Preview("0.0% · AX5") { ServingPreviewHost(abv: 0).dynamicTypeSize(.accessibility5) }
