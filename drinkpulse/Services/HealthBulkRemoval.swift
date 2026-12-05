import Foundation

/// Result of removing the app's Apple Health samples for a whole event list
/// (`HealthService.removeAllSamples(of:)`, used by Delete All Data).
struct HealthBulkRemoval: Equatable, Sendable {
    /// Per-event removals that were tried.
    let attempted: Int
    /// Per-event removals that threw.
    let failed: Int
    /// Write permission is denied while events carry a Health link, so samples may remain.
    let samplesMayRemain: Bool

    /// The user must be told to delete the remaining samples in the Health app.
    var needsUserWarning: Bool { failed > 0 || samplesMayRemain }

    static let nothingToRemove = HealthBulkRemoval(attempted: 0, failed: 0, samplesMayRemain: false)
}
