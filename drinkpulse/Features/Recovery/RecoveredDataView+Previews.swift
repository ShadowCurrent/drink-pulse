import SwiftUI

#if DEBUG
private let march = Date(timeIntervalSince1970: 1_709_456_400)
private let november = Date(timeIntervalSince1970: 1_794_250_800)
private let deletion = Date(timeIntervalSince1970: 1_800_529_200)

extension RecoveredPreview {
    static func sample(
        drinks: Int = 144, from first: Date = march, templates: Int = 0, new: Int = 37, rejected: Int = 2,
        offer: Offer? = nil, note: ProfileNote? = .currentStays
    ) -> RecoveredPreview {
        RecoveredPreview(
            drinks: drinks, dateRange: drinks == 0 ? nil : first...november, templates: templates,
            hasProfile: note != nil, new: new, existing: drinks - new - rejected, rejected: rejected,
            offer: offer ?? .drinks(new), profileNote: note
        )
    }
}

extension RestoreResult {
    static func sample(added: Int = 37, rejected: Int = 2, profile: Bool = true) -> RestoreResult {
        RestoreResult(
            addedDrinkIDs: (0..<added).map { _ in UUID() }, skipped: 105, rejected: rejected,
            profileRestored: profile, templatesAdded: 0
        )
    }
}

@MainActor
private func screen(_ content: RecoveredDataForm.Content) -> some View {
    NavigationStack {
        RecoveredDataForm(content: content, restore: {})
            .navigationTitle(String(localized: "recovered.title"))
            .navigationBarTitleDisplayMode(.inline)
    }
}

#Preview("New drinks") { screen(.init(preview: .sample())) }

#Preview("New drinks, Dark") { screen(.init(preview: .sample())).preferredColorScheme(.dark) }

#Preview("Profile only") {
    screen(.init(preview: .sample(drinks: 0, templates: 3, new: 0, rejected: 0, offer: .profile, note: .restoredToo)))
}

#Preview("Nothing new, handled") {
    screen(.init(preview: .sample(new: 0, rejected: 0, offer: .nothing), deletedAfter: deletion))
}

#Preview("Restoring") { screen(.init(preview: .sample(), activity: .restoring)) }

#Preview("Restore failed") {
    screen(.init(preview: .sample(), status: RecoveredStatus(kind: .failure, text: RecoveredDataText.restoreFailed)))
}

#Preview("Summary with rejected") { screen(.init(result: .sample(), deletedAfter: deletion)) }

#Preview("Summary, Dark, AX5") {
    screen(.init(result: .sample(), deletedAfter: deletion))
        .preferredColorScheme(.dark)
        .dynamicTypeSize(.accessibility5)
}

#Preview("12,345 drinks in ten years, AX5") {
    screen(.init(preview: .sample(
        drinks: 12_345, from: november.addingTimeInterval(-10 * 365 * 86_400), new: 12_000, note: .restoredToo
    )))
    .dynamicTypeSize(.accessibility5)
}
#endif
