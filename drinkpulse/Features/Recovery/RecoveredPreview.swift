import Foundation

/// What the user sees about a copy before anything is changed (D-10): numbers only, no list of
/// drinks. Plain values without a URL or a store type, so a JSON backup can feed the same screen in
/// Phase 15.1 (D-01).
nonisolated struct RecoveredPreview: Equatable, Sendable {
    /// What the Restore button adds. Without new drinks the button names what is left to add.
    enum Offer: Equatable, Sendable {
        case drinks(Int), profile, templates, nothing
    }

    enum ProfileNote: Equatable, Sendable {
        /// The app has no profile, so the one of the copy is restored with the drinks.
        case restoredToo
        /// The app has a profile, which a restore never changes (D-15).
        case currentStays
    }

    let drinks: Int
    let dateRange: ClosedRange<Date>?
    let templates: Int
    let hasProfile: Bool
    let new: Int
    let existing: Int
    let rejected: Int
    /// Not part of the numbers of the drinks above.
    let rejectedTemplates: Int
    let offer: Offer
    /// Nil when the copy has no profile.
    let profileNote: ProfileNote?
    /// When the user last handled the copy; nil while it is unhandled.
    var handledAt: Date?
    var deletedAfter: Date?
}

nonisolated extension RecoveredPreview {
    /// The numbers come from `MergePlan`, the function a restore uses too.
    init(records: RecoveredRecords, current: CurrentData, handledAt: Date?, deletedAfter: Date?) {
        let plan = MergePlan.make(records: records, current: current)
        self.init(
            drinks: records.events.count, dateRange: records.dateRange, templates: records.templates.count,
            hasProfile: records.profile != nil, new: plan.newDrinks.count, existing: plan.existingCount,
            rejected: plan.rejectedCount, rejectedTemplates: plan.rejectedTemplateCount, offer: Self.offer(of: plan),
            profileNote: records.profile.map { _ in plan.newProfile == nil ? .currentStays : .restoredToo },
            handledAt: handledAt, deletedAfter: deletedAfter
        )
    }

    private static func offer(of plan: MergePlan) -> Offer {
        if !plan.newDrinks.isEmpty { return .drinks(plan.newDrinks.count) }
        if plan.newProfile != nil { return .profile }
        return plan.newTemplates.isEmpty ? .nothing : .templates
    }
}
