import SwiftUI
import SwiftData

/// The guideline row: the current choice with its thresholds for the profile's sex. It pushes
/// `GuidelineSelectionView`, not the list of a `.navigationLink` picker: that list keeps the system
/// grey colours and does not take the brand background (owner decision 2026-12-16, replaces D0043-3).
struct GuidelineSection: View {
    @Bindable var profile: UserProfile

    private var title: String { String(localized: "settings.guideline.picker") }
    private var name: String { profile.guidelineChoice.displayName }
    private var thresholds: String { profile.guidelineChoice.thresholdSummary(for: profile.biologicalSex) }

    var body: some View {
        // As `ProfileSection`: the profile can be gone before Settings has noticed it.
        if !profile.isRemoved { section }
    }

    private var section: some View {
        let sex = profile.biologicalSex
        return Section {
            NavigationLink {
                GuidelineSelectionView(
                    sex: sex,
                    selection: profile.touchingBinding(\.guidelineChoice)
                )
            } label: {
                LabeledContent(title) {
                    // Explicit ink: the system value grey is ~3.4:1 on the row (audit `contrast`).
                    VStack(alignment: .trailing) {
                        Text(name)
                        Text(thresholds).font(.subheadline)
                    }
                    .foregroundStyle(Color.dpSecondaryText)
                }
            }
            .accessibilityLabel(title)
            .accessibilityValue(Text(verbatim: "\(name), \(thresholds)"))
        } header: {
            Text(String(localized: "settings.section.guideline"))
                .foregroundStyle(Color.dpSecondaryText)
        }
    }
}

#Preview {
    NavigationStack { Form { GuidelineSection(profile: .preview) } }
        .modelContainer(for: UserProfile.self, inMemory: true)
}
