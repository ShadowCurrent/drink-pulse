import SwiftUI

#if DEBUG
private let march = Date(timeIntervalSince1970: 1_709_456_400)
private let november = Date(timeIntervalSince1970: 1_794_250_800)
private let deletion = Date(timeIntervalSince1970: 1_800_529_200)

extension RecoveredPreview {
    static func sample(
        drinks: Int = 144, from first: Date = march, templates: Int = 0, new: Int = 37, rejected: Int = 2,
        rejectedTemplates: Int = 0, offer: Offer? = nil, note: ProfileNote? = .currentStays
    ) -> RecoveredPreview {
        RecoveredPreview(
            drinks: drinks, dateRange: drinks == 0 ? nil : first...november, templates: templates,
            hasProfile: note != nil, new: new, existing: drinks - new - rejected, rejected: rejected,
            rejectedTemplates: rejectedTemplates, offer: offer ?? .drinks(new), profileNote: note
        )
    }
}

extension RestoreResult {
    static func sample(
        added: Int = 37, rejected: Int = 2, rejectedTemplates: Int = 0, profile: Bool = true
    ) -> RestoreResult {
        RestoreResult(
            addedDrinkIDs: (0..<added).map { _ in UUID() }, skipped: 105, rejected: rejected,
            profileRestored: profile, templatesAdded: 0, rejectedTemplates: rejectedTemplates
        )
    }
}

@MainActor
private func screen(_ content: RecoveredDataForm.Content) -> some View {
    NavigationStack {
        RecoveredDataForm(content: content, actions: RecoveredCopyActions())
            .navigationTitle(String(localized: "recovered.title"))
            .navigationBarTitleDisplayMode(.inline)
    }
}

#Preview("New drinks") { screen(.init(preview: .sample())) }

#Preview("New drinks, Dark") { screen(.init(preview: .sample())).preferredColorScheme(.dark) }

#Preview("Profile only") {
    screen(.init(preview: .sample(drinks: 0, templates: 3, new: 0, rejected: 0, offer: .profile, note: .restoredToo)))
}

#Preview("Rejected template") { screen(.init(preview: .sample(templates: 3, rejectedTemplates: 1))) }

#Preview("Nothing new, handled") {
    screen(.init(preview: .sample(new: 0, rejected: 0, offer: .nothing), drinks: 144, isHandled: true, deletedAfter: deletion))
}

#Preview("Restoring") { screen(.init(preview: .sample(), activity: .restoring)) }

#Preview("Restore failed") {
    screen(.init(preview: .sample(), status: RecoveredStatus(kind: .failure, text: RecoveredDataText.restoreFailed)))
}

#Preview("Summary with rejected") {
    screen(.init(result: .sample(), isHandled: true, deletedAfter: deletion))
}

#Preview("Summary with a rejected template, AX5") {
    screen(.init(result: .sample(rejectedTemplates: 1), isHandled: true, deletedAfter: deletion))
        .dynamicTypeSize(.accessibility5)
}

#Preview("Summary after an export") {
    let status = RecoveredStatus(kind: .success, text: RecoveredDataText.exportSaved(leftOut: 1))
    screen(.init(result: .sample(), status: status, isHandled: true, deletedAfter: deletion))
}

#Preview("Summary, Health question") {
    screen(.init(result: .sample(), health: .offered([]), isHandled: true, deletedAfter: deletion))
}

#Preview("Summary, Health failed, Dark") {
    screen(.init(result: .sample(), health: .incomplete([]), isHandled: true, deletedAfter: deletion))
        .preferredColorScheme(.dark)
}

#Preview("Summary, writing to Health") {
    screen(.init(result: .sample(), health: .writing, isHandled: true, deletedAfter: deletion))
}

#Preview("Summary, Dark, AX5") {
    screen(.init(result: .sample(), health: .offered([]), isHandled: true, deletedAfter: deletion))
        .preferredColorScheme(.dark)
        .dynamicTypeSize(.accessibility5)
}

#Preview("12,345 drinks in ten years, AX5") {
    screen(.init(preview: .sample(
        drinks: 12_345, from: november.addingTimeInterval(-10 * 365 * 86_400), new: 12_000, note: .restoredToo
    )))
    .dynamicTypeSize(.accessibility5)
}

@MainActor
private func unreadable(status: RecoveredStatus? = nil, isHandled: Bool = false) -> some View {
    NavigationStack {
        RecoveredUnreadableView(isHandled: isHandled, status: status, isBusy: false, actions: RecoveredCopyActions())
            .navigationTitle(String(localized: "recovered.title"))
            .navigationBarTitleDisplayMode(.inline)
    }
}

#Preview("Unreadable") { unreadable() }

#Preview("Unreadable, save failed, Dark") {
    unreadable(status: RecoveredStatus(kind: .failure, text: RecoveredDataText.filesFailed), isHandled: true)
        .preferredColorScheme(.dark)
}

#Preview("Unreadable, AX5") { unreadable().dynamicTypeSize(.accessibility5) }
#endif
