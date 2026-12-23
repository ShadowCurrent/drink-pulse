import SwiftUI
import SwiftData

/// Preferences: appearance, volume unit, alcohol unit, ABV precision, currency. Each is
/// a `PreferencePicker`: a menu at standard sizes, a pushed list at accessibility sizes. Only the
/// appearance is not part of the profile, so it is the only row without one.
struct PreferencesSection: View {
    let profile: UserProfile?
    @AppStorage(AppStorageKeys.colorScheme) private var colorSchemeRaw: String = "system"

    var body: some View {
        Section {
            PreferencePicker(
                title: String(localized: "settings.appearance.mode"),
                options: [
                    ServingOption(value: "system", label: String(localized: "settings.appearance.mode.system")),
                    ServingOption(value: "light", label: String(localized: "settings.appearance.mode.light")),
                    ServingOption(value: "dark", label: String(localized: "settings.appearance.mode.dark")),
                ],
                selection: $colorSchemeRaw
            )
            if let profile = profile.ifNotRemoved { profileRows(profile) }
        } header: {
            Text(String(localized: "settings.section.preferences"))
                .foregroundStyle(Color.dpSecondaryText)
        }
    }

    @ViewBuilder
    private func profileRows(_ profile: UserProfile) -> some View {
        PreferencePicker(
            title: String(localized: "settings.volumeUnit"),
            options: [
                ServingOption(value: .metric, label: String(localized: "settings.volumeUnit.ml")),
                ServingOption(value: .usCustomary, label: String(localized: "settings.volumeUnit.usOz")),
                ServingOption(value: .imperial, label: String(localized: "settings.volumeUnit.imperialOz")),
            ],
            selection: profile.touchingBinding(\.unitSystem)
        )
        PreferencePicker(
            title: String(localized: "settings.alcoholUnit"),
            options: AlcoholUnit.allCases.map { ServingOption(value: $0, label: $0.displayName) },
            selection: profile.touchingBinding(\.alcoholUnit)
        )
        PreferencePicker(
            title: String(localized: "settings.abvPrecision"),
            options: [5, 1].map { ServingOption(value: $0, label: Self.abvPrecisionLabel(permille: $0)) },
            selection: profile.touchingBinding(\.abvStepPermille)
        )
        PreferencePicker(
            title: String(localized: "settings.currency"),
            options: CurrencyCatalog.common.map {
                ServingOption(value: $0.code, label: "\($0.code) · \($0.symbol)")
            },
            selection: profile.touchingBinding(\.currency)
        )
    }

    private static func abvPrecisionLabel(permille: Int) -> String {
        let pct = (Double(permille) / 1000.0).formatted(.percent.precision(.fractionLength(1)))
        let key = permille == 5 ? "settings.abvPrecision.coarse" : "settings.abvPrecision.fine"
        return String(format: String(localized: String.LocalizationValue(key)), pct)
    }
}

#Preview {
    Form { PreferencesSection(profile: .preview) }
        .modelContainer(for: UserProfile.self, inMemory: true)
}

#Preview("No profile") {
    Form { PreferencesSection(profile: nil) }
}

#Preview("Accessibility 5") {
    Form { PreferencesSection(profile: .preview) }
        .modelContainer(for: UserProfile.self, inMemory: true)
        .dynamicTypeSize(.accessibility5)
}
