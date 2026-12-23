import Foundation
import SwiftData

/// Apple Health after a restore (D-14).
extension RecoveredDataModel {
    @discardableResult
    func addToHealth(
        _ id: String, in context: ModelContext, using service: HealthService?, reduceMotion: Bool = false,
        save: @escaping (ModelContext) throws -> Void = { try $0.save() }
    ) -> Task<Void, Never>? { nil }

    func declineHealth(_ id: String) {}
}
