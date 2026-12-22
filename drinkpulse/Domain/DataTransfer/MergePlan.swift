import Foundation

/// What a restore of `records` would do to the data that is in the app now.
nonisolated struct MergePlan: Sendable {
    let newDrinks: [ExportRecord]
    let existingCount: Int
    let rejectedCount: Int
    let newTemplates: [TemplateRecord]
    let newProfile: ProfileRecord?

    var addsNothing: Bool { false }

    static func make(records: RecoveredRecords, current: CurrentData) -> MergePlan {
        MergePlan(newDrinks: [], existingCount: 0, rejectedCount: 0, newTemplates: [], newProfile: nil)
    }
}
