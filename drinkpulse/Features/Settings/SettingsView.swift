import SwiftUI
import SwiftData

/// Settings as a system `Form` on the Frost tint (plan 0043). Each section is its own view in
/// `Components/`; feature state stays in those views. There is one form with and without a profile
/// (15 D-16), and the sections after the preferences keep their place in it, so their state and an
/// open alert survive when the profile appears or goes away.
struct SettingsView: View {
    @Query private var profiles: [UserProfile]
    @State private var showsProfileSetup = false

    var body: some View {
        Form {
            Group {
                RecoveredDataSection()

                if let profile = profiles.first.ifNotRemoved {
                    ProfileSection(profile: profile)
                    GuidelineSection(profile: profile)
                } else {
                    ProfilePromptSection { showsProfileSetup = true }
                }

                PreferencesSection(profile: profiles.first.ifNotRemoved)

                DrinkListSection()

                NotificationsSection()

                HealthSection()

                WidgetsSection()

                PrivacySection()

                DataSection()

                #if DEBUG
                DeveloperSection()
                StoreStatusSection()
                #endif
            }
            .brandRowBackground()
        }
        .brandListBackground()
        // Outside of the rows: the pushed screen stays when handling the copy removes its row, and so do the alerts.
        .navigationDestination(for: RecoveredDataRoute.self) { $0.destination }
        .deletesAllData()
        .sheet(isPresented: $showsProfileSetup) { ProfileSetupSheet() }
        .brandNavigationTitle("tab.settings")
        .dp_logViewLoad("Settings")
    }
}

// MARK: - Previews

#Preview("With profile") {
    let config = ModelConfiguration(isStoredInMemoryOnly: true)
    let container = try! ModelContainer(
        for: ConsumptionEvent.self, DrinkTemplate.self, UserProfile.self,
        configurations: config
    )
    container.mainContext.insert(UserProfile.preview)
    return NavigationStack { SettingsView() }
        .modelContainer(container)
}

#Preview("With profile, Dark") {
    let config = ModelConfiguration(isStoredInMemoryOnly: true)
    let container = try! ModelContainer(
        for: ConsumptionEvent.self, DrinkTemplate.self, UserProfile.self,
        configurations: config
    )
    container.mainContext.insert(UserProfile.preview)
    return NavigationStack { SettingsView() }
        .modelContainer(container)
        .preferredColorScheme(.dark)
}

#Preview("With profile, Accessibility 5") {
    let config = ModelConfiguration(isStoredInMemoryOnly: true)
    let container = try! ModelContainer(
        for: ConsumptionEvent.self, DrinkTemplate.self, UserProfile.self,
        configurations: config
    )
    container.mainContext.insert(UserProfile.preview)
    return NavigationStack { SettingsView() }
        .modelContainer(container)
        .dynamicTypeSize(.accessibility5)
}

#Preview("No profile") {
    NavigationStack { SettingsView() }
        .modelContainer(
            for: [ConsumptionEvent.self, DrinkTemplate.self, UserProfile.self],
            inMemory: true
        )
}

#Preview("No profile, Accessibility 5") {
    NavigationStack { SettingsView() }
        .modelContainer(
            for: [ConsumptionEvent.self, DrinkTemplate.self, UserProfile.self],
            inMemory: true
        )
        .dynamicTypeSize(.accessibility5)
}
