import SwiftData

extension PersistentModel {
    /// The object was deleted and that delete was saved (Delete All Data). SwiftData then traps at
    /// the first read of an attribute it has not loaded since the last save. Unlike
    /// `ConsumptionEvent.isDetached` it is false for an object that was never inserted: such a one
    /// has a temporary identifier, and the first save replaces it (`PersistentIdentifier.isTemporary`).
    var isRemoved: Bool { modelContext == nil && !persistentModelID.isTemporary }
}

extension UserProfile? {
    /// Nil once the profile is removed. A view can be rendered again after the delete and before
    /// its `@Query` has the new result, so every view reads the profile through this.
    var ifNotRemoved: UserProfile? { flatMap { $0.isRemoved ? nil : $0 } }
}
