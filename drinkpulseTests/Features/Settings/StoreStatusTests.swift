import Foundation
import SwiftData
import Testing
@testable import drinkpulse

@MainActor
struct StoreStatusTests {

    private static func values(_ fixture: LaunchFixture, live: URL?, wait: Duration? = nil) -> [String: String] {
        let status = StoreStatus(location: fixture.location, liveStoreURL: live, lastLockWait: wait)
        return Dictionary(uniqueKeysWithValues: status.rows.map { ($0.title, $0.value) })
    }

    @Test func afterTheMove_showsBothStores() async throws {
        try await LaunchFixture.with { fixture in
            try fixture.makeMovedStore()
            fixture.followUp()
            fixture.followUp()
            try StoreReadyMarker(schema: "SchemaV7").write(to: fixture.location.markerURL)
            let before = try fixture.oldDataFiles()

            let values = Self.values(fixture, live: fixture.location.storeURL, wait: .milliseconds(1_234))

            #expect(values["Place"] == "App Group")
            #expect(values["Origin"] == "moved")
            #expect(values["Confirmed"] == "yes")
            #expect(values["Comparison"] == "equal")
            #expect(values["Launches since"] == "1")
            #expect(values["Old store"] == "still there")
            #expect(values["Marker schema"] == "SchemaV7")
            #expect(values["Records, old store"] == "300 drinks, 1 templates, 1 profiles")
            #expect(values["Records, new store"] == "300 drinks, 1 templates, 1 profiles")
            #expect(values["Last lock wait"] == "1234 ms")
            #expect(try fixture.oldDataFiles() == before, "looking changes nothing")
        }
    }

    @Test func afterDeleteData_theOldStoreIsGone() async throws {
        try await LaunchFixture.with { fixture in
            try fixture.makeMovedStore()
            fixture.followUp()
            #expect(fixture.removal(live: fixture.location.storeURL).run())
            let values = Self.values(fixture, live: fixture.location.storeURL)
            #expect(values["Old store"] == "gone")
            #expect(values["Records, old store"] == "none")
            #expect(values["Marker schema"] == "none")
            #expect(values["Last lock wait"] == "none")
        }
    }

    /// It names the store that was there, so it is a trace of the history too.
    @Test func aStateFileAlone_isNotGone() async throws {
        try await LaunchFixture.with { fixture in
            try fixture.write("{}", to: StoreStateFile.url(forStore: fixture.oldStoreURL))
            #expect(Self.values(fixture, live: fixture.location.storeURL)["Old store"] == "still there")
        }
    }

    @Test func atTheOldPlace_saysSo() async throws {
        try await LaunchFixture.with { fixture in
            try fixture.seed(.v7, at: fixture.oldStoreURL)
            let values = Self.values(fixture, live: fixture.oldStoreURL)
            #expect(values["Place"] == "App container")
            #expect(values["Origin"] == "no receipt")
            #expect(values["Confirmed"] == "no")
            #expect(values["Comparison"] == "none")
            #expect(values["Launches since"] == "0")
            #expect(values["Records, old store"]?.hasPrefix("2 drinks") == true)
            #expect(values["Records, new store"] == "none")
        }
    }

    @Test func unreadableFiles_areNamed() async throws {
        try await LaunchFixture.with { fixture in
            try fixture.write("damaged", to: fixture.location.receiptURL)
            try fixture.write("damaged", to: fixture.location.storeURL)
            let values = Self.values(fixture, live: URL(filePath: "/dev/null"))
            #expect(values["Place"] == "unknown")
            #expect(values["Origin"] == "receipt unreadable")
            #expect(values["Records, new store"] == "unreadable")
        }
    }

    /// The class itself is only real on an iPhone. Here it has to be what the system reports.
    @Test func protection_isThatOfTheLiveFiles() async throws {
        try await LaunchFixture.with { fixture in
            try fixture.write("store", to: fixture.location.storeURL)
            let reported = try FileManager.default.attributesOfItem(atPath: fixture.location.storeURL.path)[.protectionKey]
            let values = Self.values(fixture, live: fixture.location.storeURL)
            let name = (reported as? FileProtectionType)?.rawValue.replacingOccurrences(of: "NSFileProtection", with: "")
            #expect(values["Class of default.store"] == name ?? "not reported")
            #expect(values["Class of default.store-wal"] == "no file")
            #expect(values["Class of default.store-shm"] == "no file")
        }
    }

    /// The rows above show the class after the repair.
    @Test func theRepairOfThisLaunch_isShown() async throws {
        try await LaunchFixture.with { fixture in
            @MainActor func value(_ wrong: [FileProtection.WrongClass]?) -> String? {
                StoreStatus(location: fixture.location, liveStoreURL: nil, lastLockWait: nil, wrongClasses: wrong)
                    .rows.first { $0.title == "Wrong class at launch" }?.value
            }
            #expect(value(nil) == "not checked")
            #expect(value([]) == "none")
            #expect(value([
                FileProtection.WrongClass(file: "default.store-wal", type: .complete),
                FileProtection.WrongClass(file: "default.store-shm", type: .none),
            ]) == "default.store-wal: Complete, default.store-shm: None")
        }
    }

    @Test func withoutAnAppGroup_hasOneRow() {
        let status = StoreStatus(location: nil, liveStoreURL: nil, lastLockWait: nil)
        #expect(status.rows == [StoreStatus.Row(title: "Place", value: "no App Group")])
    }

    @Test func theCountOfTheWidget_orWhyThereIsNone() {
        #expect(StoreStatus.widgetCount(.count(18, on: 12)) == "18 drinks, 12 days")
        #expect(StoreStatus.widgetCount(.count(0, on: 0)) == "0 drinks, 0 days")
        #expect(StoreStatus.widgetCount(.openApp(.filesMissing)) == "open the app (filesMissing)")
    }
}
