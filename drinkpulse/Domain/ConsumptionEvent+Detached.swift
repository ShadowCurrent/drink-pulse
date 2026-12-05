import SwiftData

extension ConsumptionEvent {
    /// The event has no model context: it was deleted and that delete was saved (or it was never
    /// inserted). Reading an attribute SwiftData has not loaded yet traps on such an event, so a
    /// view that may get it from a stale `@Query` array (for example History rows right after
    /// Delete All Data) checks this first. `isDeleted` is no signal here: it reads `false` once
    /// the delete is saved (verified on iOS 27.2).
    var isDetached: Bool { modelContext == nil }
}
