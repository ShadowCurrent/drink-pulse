import Foundation
import SwiftData

enum SchemaV6: VersionedSchema {
    nonisolated static var versionIdentifier: Schema.Version {
        Schema.Version(6, 0, 0)
    }

    nonisolated static var models: [any PersistentModel.Type] {
        [DrinkTemplate.self, ConsumptionEvent.self, UserProfile.self]
    }
}
