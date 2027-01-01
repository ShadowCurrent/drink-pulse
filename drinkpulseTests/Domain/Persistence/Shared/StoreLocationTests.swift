import Foundation
import Testing
@testable import drinkpulse

/// Only names and URLs: no test here touches a file.
struct StoreLocationTests {
    private let location = StoreLocation(
        groupRoot: URL(filePath: "/tmp/group", directoryHint: .isDirectory),
        appSupport: URL(filePath: "/tmp/support", directoryHint: .isDirectory)
    )

    @Test func theStoreAndItsLockAndMarker_areInTheGroup() {
        #expect(location.storeFolder.path == "/tmp/group/Store")
        #expect(location.storeURL.path == "/tmp/group/Store/default.store")
        #expect(location.lockURL.path == "/tmp/group/store.lock")
        #expect(location.markerURL.path == "/tmp/group/store-ready.json")
    }

    @Test func theOldStoreAndTheReceipt_areInApplicationSupport() {
        #expect(location.oldStoreURL.path == "/tmp/support/default.store")
        #expect(location.receiptURL.path == "/tmp/support/store-move.json")
    }

    @Test func production_usesTheAppGroup_andApplicationSupport() throws {
        let group = try #require(FileManager.default.containerURL(
            forSecurityApplicationGroupIdentifier: "group.com.haniewicz.drinkpulse"
        ))
        let production = try #require(StoreLocation.production())
        #expect(production.storeURL.path == group.appending(path: "Store/default.store").path)
        #expect(production.oldStoreURL.path == URL.applicationSupportDirectory.appending(path: "default.store").path)
    }
}
