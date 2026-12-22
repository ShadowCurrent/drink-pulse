import SwiftUI

/// Stands in Settings for the profile, the guideline and the profile preferences while no profile
/// exists (15 D-16, D-18). `SettingsView` owns the sheet: this section goes away when the profile
/// appears.
struct ProfilePromptSection: View {
    let setUp: () -> Void

    var body: some View {
        Section {
            Text(String(localized: "profileSetup.prompt.message"))
                .foregroundStyle(Color.dpSecondaryText)
            Button(String(localized: "profileSetup.action"), action: setUp)
                .accessibilityIdentifier("profile.setUp")
        } header: {
            Text(String(localized: "settings.section.profile"))
                .foregroundStyle(Color.dpSecondaryText)
        }
    }
}

#Preview {
    Form { ProfilePromptSection(setUp: {}) }
}

#Preview("Accessibility 5") {
    Form { ProfilePromptSection(setUp: {}) }
        .dynamicTypeSize(.accessibility5)
}
