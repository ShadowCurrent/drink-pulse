import Foundation
import Testing
@testable import drinkpulse

/// Plan 14-02 Task 1: the persistent state file (REC-06), build identity (D-08) and the
/// pending-migration check (D-04, Pattern 5). Every value is synthetic.
@MainActor
struct StoreStateTests {

    private struct WriterFailure: Error {}

    private static let build = BuildIdentity(bundleVersion: "42", executableModifiedMillis: 1_700_000_000_123)

    private static func sampleState() -> StoreState {
        StoreState(
            schemaMarker: SchemaMarker(appSchema: "SchemaV5", fileDigest: "digest-a"),
            journal: MigrationJournal(
                phase: .rollingBack(evidenceFolderName: "evidence-1"), fromSchema: "SchemaV4",
                fromDigest: "digest-b", build: build, backupFolderName: "SchemaV4"
            ),
            failure: FailureMarker(kind: .outOfSpace, build: build, evidenceFolderName: nil, outOfSpaceRetriesUsed: 1),
            lastBackup: BackupRecord(folderName: "SchemaV4", fromSchema: "SchemaV4", fromDigest: "digest-b")
        )
    }

    private static func withTempStore(_ body: (URL) throws -> Void) rethrows {
        let storeURL = MigrationFixtures.makeTempStoreURL()
        defer {
            MigrationFixtures.removeStoreFiles(at: storeURL)
            try? FileManager.default.removeItem(at: StoreStateFile.url(forStore: storeURL))
        }
        try body(storeURL)
    }

    // MARK: - StoreStateFile

    @Test func stateFile_sitsNextToStore_withStateJsonSuffix() {
        let storeURL = URL(fileURLWithPath: "/tmp/dir/default.store")
        #expect(StoreStateFile.url(forStore: storeURL).path == "/tmp/dir/default.store.state.json")
    }

    @Test func saveThenLoad_returnsEqualState() throws {
        try Self.withTempStore { storeURL in
            let url = StoreStateFile.url(forStore: storeURL)
            try StoreStateFile.save(Self.sampleState(), at: url, protectionFrom: nil)
            #expect(StoreStateFile.load(at: url) == .loaded(Self.sampleState()))
        }
    }

    @Test func load_missingFile_returnsFresh() {
        Self.withTempStore { storeURL in
            #expect(StoreStateFile.load(at: StoreStateFile.url(forStore: storeURL)) == .fresh)
        }
    }

    @Test func load_garbageBytes_returnsUnreadable() throws {
        try Self.withTempStore { storeURL in
            let url = StoreStateFile.url(forStore: storeURL)
            try Data("not json {".utf8).write(to: url)
            #expect(StoreStateFile.load(at: url) == .unreadable)
        }
    }

    @Test func load_newerFormatVersion_returnsUnreadable() throws {
        try Self.withTempStore { storeURL in
            let url = StoreStateFile.url(forStore: storeURL)
            var state = Self.sampleState()
            state.formatVersion = StoreState.currentFormatVersion + 1
            try StoreStateFile.save(state, at: url, protectionFrom: nil)
            #expect(StoreStateFile.load(at: url) == .unreadable)
        }
    }

    @Test func failedSave_keepsPreviousContentLoadable() throws {
        try Self.withTempStore { storeURL in
            let url = StoreStateFile.url(forStore: storeURL)
            try StoreStateFile.save(Self.sampleState(), at: url, protectionFrom: nil)
            var changed = Self.sampleState()
            changed.failure = nil
            #expect(throws: StoreStateFile.SaveError.self) {
                try StoreStateFile.save(changed, at: url, protectionFrom: nil) { _, _ in throw WriterFailure() }
            }
            #expect(StoreStateFile.load(at: url) == .loaded(Self.sampleState()))
        }
    }

    // MARK: - BuildIdentity

    @Test func buildIdentity_roundTripsThroughJSON() throws {
        let data = try JSONEncoder().encode(Self.build)
        #expect(try JSONDecoder().decode(BuildIdentity.self, from: data) == Self.build)
    }

    @Test func buildIdentity_differingByOneMillisecond_isNotEqual() {
        let other = BuildIdentity(bundleVersion: "42", executableModifiedMillis: Self.build.executableModifiedMillis + 1)
        #expect(other != Self.build)
    }

    @Test func buildIdentity_differingByBundleVersion_isNotEqual() {
        let other = BuildIdentity(bundleVersion: "43", executableModifiedMillis: Self.build.executableModifiedMillis)
        #expect(other != Self.build)
    }

    // MARK: - pendingReason (D-04, Pattern 5)

    private static func loaded(_ marker: SchemaMarker?) -> StoreStateFile.LoadResult {
        .loaded(StoreState(schemaMarker: marker))
    }

    private static let marker = SchemaMarker(appSchema: "SchemaV5", fileDigest: "d1")

    @Test func pending_noStoreFile_isNil() {
        let reason = StoreState.pendingReason(load: .unreadable, storeExists: false, currentAppSchema: "SchemaV5", fileDigest: nil)
        #expect(reason == nil)
    }

    @Test func pending_markerMissing_isNoMarker() {
        let reason = StoreState.pendingReason(load: .fresh, storeExists: true, currentAppSchema: "SchemaV5", fileDigest: "d1")
        #expect(reason == .noMarker)
    }

    @Test func pending_appSchemaDiffers_isSchemaChanged() {
        let reason = StoreState.pendingReason(load: Self.loaded(Self.marker), storeExists: true, currentAppSchema: "SchemaV6", fileDigest: "d1")
        #expect(reason == .schemaChanged)
    }

    @Test func pending_metadataUnreadable_isMetadataUnreadable() {
        let reason = StoreState.pendingReason(load: Self.loaded(Self.marker), storeExists: true, currentAppSchema: "SchemaV5", fileDigest: nil)
        #expect(reason == .metadataUnreadable)
    }

    @Test func pending_digestDiffers_isDigestChanged() {
        let reason = StoreState.pendingReason(load: Self.loaded(Self.marker), storeExists: true, currentAppSchema: "SchemaV5", fileDigest: "d2")
        #expect(reason == .digestChanged)
    }

    @Test func pending_stateUnreadable_isStateUnreadable() {
        let reason = StoreState.pendingReason(load: .unreadable, storeExists: true, currentAppSchema: "SchemaV5", fileDigest: "d1")
        #expect(reason == .stateUnreadable)
    }

    @Test func pending_allEqual_isNil() {
        let reason = StoreState.pendingReason(load: Self.loaded(Self.marker), storeExists: true, currentAppSchema: "SchemaV5", fileDigest: "d1")
        #expect(reason == nil)
    }
}
