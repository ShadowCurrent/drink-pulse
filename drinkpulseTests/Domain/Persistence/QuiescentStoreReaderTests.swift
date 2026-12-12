import Foundation
import Testing
@testable import drinkpulse

/// Plan 14-04 (ruling): the read-only reader the coordinator uses before any container exists.
/// A plain read-only open cannot open a WAL store without its `-shm` (14-02 finding, rc 14);
/// a cleanly closed store has no sidecars, so the reader must still read it.
@MainActor
struct QuiescentStoreReaderTests {

    @Test func sidecarLessStore_digestEqualsDigestWithSidecars() throws {
        try StoreOpenHarness.with { harness in
            try harness.seed()
            let withSidecars = try StoreMetadataReader.read(at: harness.storeURL).digest
            try StoreFailureFixture.removeSidecars(of: harness.storeURL)
            #expect(QuiescentStoreReader.digest(at: harness.storeURL) == withSidecars)
        }
    }

    @Test func sidecarLessStore_quickCheckIsOk() throws {
        try StoreOpenHarness.with { harness in
            try harness.seed()
            try StoreFailureFixture.removeSidecars(of: harness.storeURL)
            #expect(QuiescentStoreReader.quickCheck(harness.storeURL) == .ok)
        }
    }

    @Test func sidecarLessStore_readsLeaveTheDirectoryByteIdentical() throws {
        try StoreOpenHarness.with { harness in
            try harness.seed()
            try StoreFailureFixture.removeSidecars(of: harness.storeURL)
            let before = harness.snapshot()
            _ = QuiescentStoreReader.digest(at: harness.storeURL)
            _ = QuiescentStoreReader.quickCheck(harness.storeURL)
            #expect(harness.snapshot() == before)
        }
    }

    @Test func storeWithNonEmptyWal_readsThroughTheWal() throws {
        try StoreOpenHarness.with { harness in
            let container = try StoreFailureFixture.makeSeededContainer(at: harness.storeURL, events: 3)
            try withExtendedLifetime(container) {
                let wal = StoreFailureFixture.sidecarURL(harness.storeURL, suffix: "-wal")
                #expect((StoreFailureFixture.fileSize(wal) ?? 0) > 0)
                let plain = try StoreMetadataReader.read(at: harness.storeURL).digest
                #expect(QuiescentStoreReader.digest(at: harness.storeURL) == plain)
                #expect(QuiescentStoreReader.quickCheck(harness.storeURL) == .ok)
            }
        }
    }

    @Test func missingStore_digestIsNil_andQuickCheckIsNotOk() throws {
        try StoreOpenHarness.with { harness in
            #expect(QuiescentStoreReader.digest(at: harness.storeURL) == nil)
            #expect(QuiescentStoreReader.quickCheck(harness.storeURL) != .ok)
            #expect(!harness.exists(harness.storeURL))
        }
    }

    @Test func garbageStore_quickCheckIsNotOk() throws {
        try StoreOpenHarness.with { harness in
            try Data(repeating: 0x41, count: 4096).write(to: harness.storeURL)
            #expect(QuiescentStoreReader.quickCheck(harness.storeURL) != .ok)
            #expect(QuiescentStoreReader.digest(at: harness.storeURL) == nil)
        }
    }
}
