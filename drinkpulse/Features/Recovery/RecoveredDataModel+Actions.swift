import Foundation
import SwiftData

extension RecoveredDataModel {
    @discardableResult
    func screenAppeared(_ id: String, isNew: Bool, in context: ModelContext) -> Bool { true }
    func screenDisappeared(_ id: String) {}
    func refreshPreview(
        _ id: String, in context: ModelContext,
        fetch: (ModelContext) throws -> CurrentData = CurrentData.fetch(from:)
    ) {}

    @discardableResult
    func restore(
        _ id: String, in context: ModelContext, reduceMotion: Bool = false,
        save: @escaping (ModelContext) throws -> Void = { try $0.save() }
    ) -> Task<Void, Never>? { nil }
}
