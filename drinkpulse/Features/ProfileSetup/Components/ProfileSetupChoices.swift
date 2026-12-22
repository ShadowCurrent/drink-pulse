import SwiftUI

/// The four groups of the profile sheet: sex, guideline, volume unit and alcohol unit. The limits
/// under the guidelines appear only after a sex is chosen.
struct ProfileSetupChoices: View {
    @Bindable var vm: ProfileSetupViewModel

    var body: some View {
        group(String(localized: "onboarding.profile.sex"), message: String(localized: "onboarding.profile.body")) {
            SexChoice(selection: $vm.sex)
        }
        group(String(localized: "settings.guideline.picker"), message: String(localized: "onboarding.guideline.body")) {
            choices(GuidelineChoice.selectable, selection: $vm.guideline, identifier: "guidelineChoiceRow",
                    title: \.displayName, detail: vm.thresholdText(for:))
        }
        group(String(localized: "settings.volumeUnit")) {
            choices([.metric, .usCustomary, .imperial], selection: $vm.unitSystem, identifier: "volumeUnitRow",
                    title: Self.title(for:))
        }
        group(String(localized: "settings.alcoholUnit")) {
            choices([.standardDrinks, .grams], selection: $vm.alcoholUnit, identifier: "alcoholUnitRow",
                    title: \.displayName)
        }
    }

    private func group(
        _ title: String, message: String? = nil, @ViewBuilder content: () -> some View
    ) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(title)
                .font(.headline)
                .accessibilityAddTraits(.isHeader)
            if let message {
                Text(message)
                    .font(.subheadline)
                    .foregroundStyle(Color.dpSecondaryText)
            }
            content()
        }
    }

    private func choices<Value: Hashable & RawRepresentable<String>>(
        _ options: [Value], selection: Binding<Value>, identifier: String,
        title: @escaping (Value) -> String, detail: @escaping (Value) -> String? = { _ in nil }
    ) -> some View {
        OnboardingCard {
            ForEach(options, id: \.self) { option in
                if option != options.first {
                    Divider().padding(.leading, CardMetrics.padding)
                }
                OnboardingChoiceRow(
                    title: title(option), detail: detail(option), isSelected: selection.wrappedValue == option,
                    identifier: "\(identifier).\(option.rawValue)"
                ) {
                    selection.wrappedValue = option
                }
            }
        }
    }

    /// The names of Settings > Volume Unit.
    private static func title(for unit: UnitSystem) -> String {
        switch unit {
        case .metric: String(localized: "settings.volumeUnit.ml")
        case .usCustomary: String(localized: "settings.volumeUnit.usOz")
        case .imperial: String(localized: "settings.volumeUnit.imperialOz")
        }
    }
}

#Preview {
    ScrollView {
        VStack(alignment: .leading, spacing: 24) { ProfileSetupChoices(vm: ProfileSetupViewModel()) }.padding()
    }
    .background { BrandBackdrop().ignoresSafeArea() }
}
