import Foundation
import Testing
@testable import drinkpulse

/// Plan 14-04 Task 1: failure-marker block checks (REC-05, D-07, D-08) and retention after a
/// successful open (D-16, REC-11).
extension StoreOpenCoordinatorTests {

    static let otherBuild = BuildIdentity(bundleVersion: "6", executableModifiedMillis: 999)

    static func failure(_ kind: FailureKind, build: BuildIdentity, retries: Int = 0) -> FailureMarker {
        FailureMarker(kind: kind, build: build, evidenceFolderName: "E", outOfSpaceRetriesUsed: retries)
    }

    // MARK: - migrationFailed (edge REC-05/idempotency)

    @Test func migrationFailedMarker_sameBuild_fiveLaunches_neverOpen_andChangeNothing() throws {
        try StoreOpenHarness.with { harness in
            try harness.seed()
            try harness.saveState(StoreState(failure: Self.failure(.migrationFailed, build: harness.build)))
            let before = harness.snapshot()
            for _ in 0..<5 {
                let error = try #require(harness.launchError())
                #expect(error.diagnostics.diagnosis == .cannotOpenWithThisVersion(.migrationFailed))
                #expect(!error.allowsManualRetry)
                #expect(error.diagnostics.marker == .init(kind: .migrationFailed, sameBuild: true))
            }
            #expect(harness.openCalls == 0)
            #expect(harness.snapshot() == before)
        }
    }

    @Test func migrationFailedMarker_otherBuild_opens() throws {
        try StoreOpenHarness.with { harness in
            try harness.seed()
            try harness.saveState(StoreState(failure: Self.failure(.migrationFailed, build: Self.otherBuild)))
            guard case .success = harness.launch() else { Issue.record("open failed"); return }
            #expect(harness.openCalls == 1)
            #expect(harness.loadState()?.failure == nil)
        }
    }

    // MARK: - outOfSpace (edge REC-05/boundary)

    @Test func outOfSpaceMarker_noRetryUsed_recordsOneRetryBeforeOpening() throws {
        try StoreOpenHarness.with { harness in
            try harness.seed()
            try harness.saveState(StoreState(failure: Self.failure(.outOfSpace, build: harness.build, retries: 0)))
            guard case .success = harness.launch() else { Issue.record("open failed"); return }
            #expect(harness.openCalls == 1)
            #expect(harness.stateSeenByOpen.first??.failure?.outOfSpaceRetriesUsed == 1)
            #expect(harness.loadState()?.failure == nil)
        }
    }

    /// Final review I3: a preflight that is still short does not use up the build's one retry.
    @Test func outOfSpaceMarker_preflightStillShort_keepsTheRetry() throws {
        try StoreOpenHarness.with { harness in
            try harness.seed()
            try harness.saveState(StoreState(failure: Self.failure(.outOfSpace, build: harness.build, retries: 0)))
            harness.available = 10_000_000
            let error = try #require(harness.launchError())
            guard case .lowSpace = error.variant else { Issue.record("expected lowSpace, got \(error.variant)"); return }
            #expect(harness.loadState()?.failure?.outOfSpaceRetriesUsed == 0)
            #expect(harness.openCalls == 0)
        }
    }

    @Test func outOfSpaceMarker_retryUsed_throwsLowSpace_withoutOpening() throws {
        try StoreOpenHarness.with { harness in
            try harness.seed()
            try harness.saveState(StoreState(failure: Self.failure(.outOfSpace, build: harness.build, retries: 1)))
            let error = try #require(harness.launchError())
            guard case .lowSpace = error.variant else { Issue.record("expected lowSpace, got \(error.variant)"); return }
            #expect(error.diagnostics.marker == .init(kind: .outOfSpace, sameBuild: true))
            #expect(harness.openCalls == 0)
        }
    }

    @Test func outOfSpaceMarker_retryUsedOnOtherBuild_opens() throws {
        try StoreOpenHarness.with { harness in
            try harness.seed()
            try harness.saveState(StoreState(failure: Self.failure(.outOfSpace, build: Self.otherBuild, retries: 1)))
            guard case .success = harness.launch() else { Issue.record("open failed"); return }
            #expect(harness.stateSeenByOpen.first??.failure?.build == harness.build)
            #expect(harness.stateSeenByOpen.first??.failure?.outOfSpaceRetriesUsed == 1)
        }
    }

    // MARK: - Retention (D-16, REC-11)

    @Test func successOnNewBuild_prunesOldEvidence_andKeepsManifestlessFolder() throws {
        try StoreOpenHarness.with { harness in
            try harness.seed()
            let old = harness.recoveryRoot.appendingPathComponent("old", isDirectory: true)
            let legacy = harness.recoveryRoot.appendingPathComponent("legacy", isDirectory: true)
            for folder in [old, legacy] {
                try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
            }
            try RecoveryManifest(kind: .evidence, createdBuild: Self.otherBuild).write(to: old)
            guard case .success = harness.launch() else { Issue.record("open failed"); return }
            #expect(harness.folders(in: harness.recoveryRoot) == ["legacy"])
        }
    }
}
