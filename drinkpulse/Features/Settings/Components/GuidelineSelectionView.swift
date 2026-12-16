import SwiftUI

/// The guideline options on the brand background, with a checkmark on the current one (HIG Lists
/// and tables). Same look as Edit Drink's `DrinkTypeSelectionView`; a tap picks and goes back.
struct GuidelineSelectionView: View {
    let sex: BiologicalSex
    @Binding var selection: GuidelineChoice

    @Environment(\.dismiss) private var dismiss

    var body: some View {
        List {
            ForEach(GuidelineChoice.selectable, id: \.self) { choice in
                row(choice)
            }
            .brandRowBackground()
        }
        .brandListBackground()
        .navigationTitle(String(localized: "settings.guideline.picker"))
        .navigationBarTitleDisplayMode(.inline)
    }

    private func row(_ choice: GuidelineChoice) -> some View {
        let isSelected = choice == selection
        return Button {
            selection = choice
            dismiss()
        } label: {
            HStack {
                VStack(alignment: .leading) {
                    Text(choice.displayName).foregroundStyle(Color.primary)
                    Text(choice.thresholdSummary(for: sex))
                        .font(.subheadline)
                        .foregroundStyle(Color.dpSecondaryText)
                }
                Spacer()
                if isSelected {
                    Image(systemName: "checkmark")
                        .foregroundStyle(Color.accentColor)
                        .accessibilityHidden(true)
                }
            }
        }
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }
}

private struct GuidelineSelectionPreview: View {
    @State private var choice = GuidelineChoice.who

    var body: some View {
        NavigationStack { GuidelineSelectionView(sex: .female, selection: $choice) }
    }
}

#Preview("Light") { GuidelineSelectionPreview() }
#Preview("Dark") { GuidelineSelectionPreview().preferredColorScheme(.dark) }
#Preview("AX5") { GuidelineSelectionPreview().dynamicTypeSize(.accessibility5) }
