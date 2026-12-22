import SwiftUI

/// The choice of biological sex, shared by About You and the profile sheet. A nil selection shows
/// nothing selected (D0048-4).
struct SexChoice: View {
    @Binding var selection: BiologicalSex?

    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    /// Domain `BiologicalSex` is not `CaseIterable`; the order matches Settings.
    private static let options: [BiologicalSex] = [.male, .female]

    /// A segmented control's labels do not grow with Dynamic Type, so at accessibility sizes the
    /// same choice is a card of rows with a checkmark (round 21, D0048-7).
    var body: some View {
        if dynamicTypeSize.isAccessibilitySize {
            OnboardingCard {
                ForEach(Self.options, id: \.self) { option in
                    if option != Self.options.first {
                        Divider().padding(.leading, CardMetrics.padding)
                    }
                    OnboardingChoiceRow(
                        title: Self.title(for: option),
                        isSelected: selection == option,
                        identifier: "sexChoiceRow.\(option.rawValue)"
                    ) {
                        selection = option
                    }
                }
            }
        } else {
            // `Optional` tags, so a nil selection shows no segment selected.
            Picker(String(localized: "onboarding.profile.sex"), selection: $selection) {
                ForEach(Self.options, id: \.self) { option in
                    Text(Self.title(for: option)).tag(Optional(option))
                }
            }
            .pickerStyle(.segmented)
        }
    }

    private static func title(for sex: BiologicalSex) -> String {
        switch sex {
        case .male: String(localized: "settings.sex.male")
        case .female: String(localized: "settings.sex.female")
        }
    }
}

private struct SexChoicePreview: View {
    @State var selection: BiologicalSex?
    var body: some View {
        SexChoice(selection: $selection).padding().background { BrandBackdrop().ignoresSafeArea() }
    }
}

#Preview("Nothing chosen") { SexChoicePreview() }

#Preview("AX5 · chosen") { SexChoicePreview(selection: .female).dynamicTypeSize(.accessibility5) }
