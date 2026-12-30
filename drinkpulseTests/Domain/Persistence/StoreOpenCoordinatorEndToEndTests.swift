import Foundation
import SwiftData
import Testing
@testable import drinkpulse

/// Plan 14-05 Task 1: the safety net on real files with real migration plans (REC-04, REC-05,
/// REC-06). Each `launch` is one app process: a fresh coordinator and a fresh rollback gate.
/// Since the 14-04 final review (I2) the failing process moves the changed set into evidence and
/// the next process restores the backup before any container exists.
@MainActor
struct StoreOpenCoordinatorEndToEndTests {

    static let buildA = BuildIdentity(bundleVersion: "41", executableModifiedMillis: 1_000)
    static let buildB = BuildIdentity(bundleVersion: "42", executableModifiedMillis: 2_000)

    // MARK: - Success (REC-04)

    @Test func v1Store_realPlan_migratesWithOneVerifiedBackup_markerSet_noJournal_eventsIntact() throws {
        try E2EStore.with { store in
            _ = try MigrationFixtures.seedV1Store(at: store.storeURL)
            let container = try StoreBootstrap.makeContainer(
                schema: MigrationFixtures.liveSchema(),
                configuration: MigrationFixtures.liveConfiguration(at: store.storeURL),
                backupRoot: store.backupRoot, recoveryRoot: store.recoveryRoot
            )
            #expect(try container.mainContext.fetchCount(FetchDescriptor<ConsumptionEvent>()) == 2)
            #expect(store.folders(in: store.backupRoot).count == 1)
            let state = try #require(store.loadState())
            #expect(state.schemaMarker?.appSchema == "SchemaV7")
            #expect(state.journal == nil)
            #expect(state.failure == nil)
        }
    }

    // MARK: - Unchanged failed migration (REC-05)

    @Test func willMigrateThrows_unchangedStore_marksFailed_withoutEvidence_blocksBuild_newBuildOpens() throws {
        try E2EStore.with { store in
            _ = try MigrationFixtures.seedV6Store(at: store.storeURL)
            let before = try E2EStore.bytes(of: store.storeURL)

            let first = store.launch(plan: ThrowingWillMigratePlan.self, build: Self.buildA)
            #expect(first.diagnosis == .cannotOpenWithThisVersion(.migrationFailed))
            #expect(try E2EStore.bytes(of: store.storeURL) == before, "live set changed by a failed willMigrate")
            #expect(try E2EStore.bytes(of: store.backupMain) == before, "backup differs from the pre-migration set")
            #expect(store.folders(in: store.recoveryRoot).isEmpty, "evidence kept for an unchanged store")
            #expect(store.loadState()?.failure?.kind == .migrationFailed)
            #expect(store.loadState()?.failure?.build == Self.buildA)

            let blocked = store.launch(plan: MigrationPlan.self, build: Self.buildA)
            #expect(blocked.diagnosis == .cannotOpenWithThisVersion(.migrationFailed))
            #expect(blocked.openCalls == 0)

            let retried = store.launch(plan: MigrationPlan.self, build: Self.buildB)
            #expect(retried.eventCount == 2)
            #expect(store.loadState()?.failure == nil)
        }
    }

    // MARK: - Changed failed migration (REC-05, REC-06)

    /// From V5, `v5ToV6` has already committed when `v6ToV7` throws; the backup is still the V5 store.
    @Test(arguments: [RecoveredCopyFixture.Seed.v4, .v5, .v6])
    func didMigrateThrows_changedStore_keepsEvidence_restoresBackup_blocksBuild_newBuildOpensAndPrunes(
        seed: RecoveredCopyFixture.Seed
    ) throws {
        try E2EStore.with { store in
            try seed.write(to: store.storeURL)
            let before = try E2EStore.bytes(of: store.storeURL, includeShm: false)

            let first = store.launch(plan: ThrowingDidMigratePlan.self, build: Self.buildA)
            #expect(first.diagnosis == .cannotOpenWithThisVersion(.migrationFailed))
            let evidence = store.folders(in: store.recoveryRoot)
            try #require(evidence.count == 1, "expected one evidence folder")
            let evidenceFolder = store.recoveryRoot.appendingPathComponent(evidence[0], isDirectory: true)
            #expect(RecoveryManifest.read(in: evidenceFolder).kind == .evidence)
            let failedMain = evidenceFolder.appendingPathComponent(store.storeURL.lastPathComponent)
            #expect(try E2EStore.bytes(of: failedMain, includeShm: false) != before, "evidence holds unchanged files")
            #expect(store.loadState()?.failure?.kind == .migrationFailed)

            // Next process, same build: restores the backup, stays blocked, never opens.
            let restored = store.launch(plan: MigrationPlan.self, build: Self.buildA)
            #expect(restored.diagnosis == .cannotOpenWithThisVersion(.migrationFailed))
            #expect(restored.openCalls == 0)
            #expect(try E2EStore.bytes(of: store.storeURL, includeShm: false) == before, "backup not restored")

            let blocked = store.launch(plan: MigrationPlan.self, build: Self.buildA)
            #expect(blocked.diagnosis == .cannotOpenWithThisVersion(.migrationFailed))
            #expect(blocked.openCalls == 0)

            var drinks: Set<UUID> = []
            store.onOpened = { container in
                drinks = Set(try container.mainContext.fetch(FetchDescriptor<ConsumptionEvent>()).map(\.uuid))
            }
            let retried = store.launch(plan: MigrationPlan.self, build: Self.buildB)
            #expect(retried.eventCount == 2)
            #expect(drinks == seed.drinkUUIDs)
            #expect(store.loadState()?.failure == nil)
            #expect(store.folders(in: store.recoveryRoot).isEmpty, "evidence from the failed build not pruned")
        }
    }

    // MARK: - Error shape (Pitfall 2)

    /// A custom stage that throws surfaces from `ModelContainer.init` with this shape on the
    /// iOS 27.2 simulator (12-ERROR-SHAPES.md, "Phase 14 addition"). Only the case name, domain
    /// and code are compared; never the description.
    @Test(arguments: [ThrowingStage.willMigrate, .didMigrate])
    func throwingStage_errorShape_isPinned(stage: ThrowingStage) throws {
        try E2EStore.with { store in
            _ = try MigrationFixtures.seedV6Store(at: store.storeURL)
            let result = store.launch(plan: stage.plan, build: Self.buildA)
            let thrown = try #require(result.openError, "the open did not throw")
            let bridged = thrown as NSError
            let caseName = StoreErrorShape.caseName(of: thrown)
            let domain = bridged.domain
            let code = bridged.code
            #expect(caseName == ThrowingStage.pinnedCaseName, "error shape changed for \(stage): review the Phase 14 classifier")
            #expect(domain == ThrowingStage.pinnedDomain, "domain changed for \(stage)")
            #expect(code == ThrowingStage.pinnedCode, "code changed for \(stage)")
        }
    }
}

enum ThrowingStage: String, CustomStringConvertible, Sendable {
    case willMigrate, didMigrate

    static let pinnedCaseName = "loadIssueModelContainer"
    static let pinnedDomain = "SwiftData.SwiftDataError"
    static let pinnedCode = 1

    var plan: any SchemaMigrationPlan.Type {
        switch self {
        case .willMigrate: ThrowingWillMigratePlan.self
        case .didMigrate: ThrowingDidMigratePlan.self
        }
    }

    var description: String { rawValue }
}
