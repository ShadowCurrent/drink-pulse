import Foundation
import Testing
@testable import drinkpulse

/// Plan 14-02 Task 3: recovery manifest and the retention rule (REC-11, D-16, D-17). Only
/// evidence from another build and handled snapshots past 30 days are ever deletable.
@MainActor
struct RecoveryRetentionTests {

    private static let current = BuildIdentity(bundleVersion: "2", executableModifiedMillis: 2_000)
    private static let older = BuildIdentity(bundleVersion: "1", executableModifiedMillis: 1_000)
    private static let now = Date(timeIntervalSince1970: 1_800_000_000)
    private static let thirtyDays: TimeInterval = 30 * 86_400

    private static func deletable(_ manifest: RecoveryManifest) -> Bool {
        RecoveryRetention.deletableFolderNames([(name: "f", manifest: manifest)], now: now, currentBuild: current) == ["f"]
    }

    private static func snapshot(handledAt: Date?) -> RecoveryManifest {
        RecoveryManifest(kind: .snapshot, createdBuild: nil, handledAt: handledAt)
    }

    // MARK: - Manifest

    @Test func read_missingManifest_isUnhandledSnapshot() throws {
        try StoreFailureFixture.withTemporaryDirectory { folder in
            #expect(RecoveryManifest.read(in: folder) == Self.snapshot(handledAt: nil))
        }
    }

    @Test func read_garbageManifest_isUnhandledSnapshot() throws {
        try StoreFailureFixture.withTemporaryDirectory { folder in
            try Data("{ nope".utf8).write(to: folder.appendingPathComponent(RecoveryManifest.fileName))
            #expect(RecoveryManifest.read(in: folder) == Self.snapshot(handledAt: nil))
        }
    }

    @Test func writtenEvidenceManifest_roundTrips() throws {
        try StoreFailureFixture.withTemporaryDirectory { folder in
            let manifest = RecoveryManifest(kind: .evidence, createdBuild: Self.older, handledAt: nil)
            try manifest.write(to: folder)
            #expect(RecoveryManifest.read(in: folder) == manifest)
        }
    }

    // MARK: - Rule

    @Test func evidence_fromCurrentBuild_isKept() {
        #expect(!Self.deletable(RecoveryManifest(kind: .evidence, createdBuild: Self.current, handledAt: nil)))
    }

    @Test func evidence_fromAnotherBuild_isDeletable() {
        #expect(Self.deletable(RecoveryManifest(kind: .evidence, createdBuild: Self.older, handledAt: nil)))
    }

    @Test func snapshot_unhandled_isKept() {
        #expect(!Self.deletable(Self.snapshot(handledAt: nil)))
    }

    @Test func snapshot_handledOneSecondShortOf30Days_isKept() {
        #expect(!Self.deletable(Self.snapshot(handledAt: Self.now.addingTimeInterval(-Self.thirtyDays + 1))))
    }

    @Test func snapshot_handledExactly30DaysAgo_isDeletable() {
        #expect(Self.deletable(Self.snapshot(handledAt: Self.now.addingTimeInterval(-Self.thirtyDays))))
    }

    // MARK: - Prune

    @Test func prune_keepsFolderWithoutManifest_andWritesNoManifest() throws {
        try StoreFailureFixture.withTemporaryDirectory { root in
            let legacy = root.appendingPathComponent("2026-01-01-legacy", isDirectory: true)
            let evidence = root.appendingPathComponent("evidence-old", isDirectory: true)
            for folder in [legacy, evidence] {
                try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
            }
            try RecoveryManifest(kind: .evidence, createdBuild: Self.older, handledAt: nil).write(to: evidence)

            RecoveryRetention.prune(root: root, now: Self.now, currentBuild: Self.current)

            #expect(try FileManager.default.contentsOfDirectory(atPath: root.path) == ["2026-01-01-legacy"])
            #expect(try FileManager.default.contentsOfDirectory(atPath: legacy.path).isEmpty)
        }
    }
}
