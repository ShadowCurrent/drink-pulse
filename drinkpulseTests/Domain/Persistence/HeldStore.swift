import Foundation
import SwiftData
@testable import drinkpulse

/// TEST TARGET ONLY. Keeps a SwiftData object, and with it the SQLite connections of its store,
/// alive past the point where the app has let go of it. Forces the late close that otherwise
/// happens only now and then, mostly on a busy machine.
nonisolated final class HeldStore: @unchecked Sendable {
    static let shared = HeldStore()

    private let lock = NSLock()
    private var object: AnyObject?
    private var delay: TimeInterval?

    /// Objects held from now on are released by themselves after `delay`; nil keeps them until `release()`.
    func releaseAutomatically(after delay: TimeInterval?) { lock.withLock { self.delay = delay } }

    func hold(_ object: AnyObject) {
        let delay = lock.withLock {
            self.object = object
            return self.delay
        }
        guard let delay else { return }
        DispatchQueue.global().asyncAfter(deadline: .now() + delay) { self.release() }
    }

    func release() {
        // The object is released outside the lock, because that closes the store.
        let held = lock.withLock {
            defer { object = nil }
            return object
        }
        withExtendedLifetime(held) {}
    }
}

/// TEST TARGET ONLY. `ThrowingDidMigratePlan` whose migration context outlives the failed open.
enum HoldingDidMigratePlan: SchemaMigrationPlan {
    nonisolated static var schemas: [any VersionedSchema.Type] { MigrationPlan.schemas }

    nonisolated static var stages: [MigrationStage] {
        [MigrationPlan.v1ToV2, MigrationPlan.v2ToV3, MigrationPlan.v3ToV4,
         MigrationPlan.v4ToV5, MigrationPlan.v5ToV6, v6ToV7]
    }

    nonisolated static let v6ToV7 = MigrationStage.custom(
        fromVersion: SchemaV6.self,
        toVersion: SchemaV7.self,
        willMigrate: nil,
        didMigrate: { context in
            defer { HeldStore.shared.hold(context) }
            try ThrowingDidMigratePlan.saveChangeAndThrow(context)
        }
    )
}
