import Foundation
import Testing
@testable import drinkpulse

/// The simulator does not keep a protection class (it reads back as nil), so only an iPhone can show that
/// the class arrives.
@MainActor
struct FileProtectionTests {
    @Test func test_apply_setsTheClassOfEverythingThatExists() throws {
        try StoreFailureFixture.withTemporaryDirectory { root in
            let group = root.appending(path: "Group", directoryHint: .isDirectory)
            let location = StoreLocation(groupRoot: group, appSupport: root.appending(path: "App"))
            var items: [String] = []
            FileProtection.apply(to: location, setClass: { items.append($0.lastPathComponent) })
            #expect(items.isEmpty, "nothing is there, and a missing item is no error")

            try FileManager.default.createDirectory(at: location.storeFolder, withIntermediateDirectories: true)
            let all = ["default.store", "default.store-wal", "default.store-shm", "default.store.state.json"]
            for name in all { try Data().write(to: location.storeFolder.appending(path: name)) }
            try Data().write(to: location.lockURL)
            try Data().write(to: location.markerURL)
            try Data().write(to: group.appending(path: "widget-summary.json"))
            FileProtection.apply(to: location, setClass: { items.append($0.lastPathComponent) })
            #expect(items.sorted() == (all + ["Store", "store-ready.json", "store.lock"]).sorted(),
                    "the file of the Today widget keeps its stricter class")
        }
    }

    @Test func test_setUntilFirstUnlock_keepsTheContents() throws {
        try StoreFailureFixture.withTemporaryDirectory { folder in
            let file = folder.appending(path: "default.store")
            try Data("main".utf8).write(to: file)

            FileProtection.setUntilFirstUnlock(file)
            FileProtection.setUntilFirstUnlock(folder)

            #expect(try MoveFixture.files(in: folder) == ["default.store": Data("main".utf8)])
        }
    }

    /// A class that cannot be set must not stop a launch.
    @Test func test_setUntilFirstUnlock_ofAMissingFile_changesNothing() throws {
        try StoreFailureFixture.withTemporaryDirectory { folder in
            FileProtection.setUntilFirstUnlock(folder.appending(path: "default.store"))
            let files = try MoveFixture.files(in: folder)
            #expect(files.isEmpty)
        }
    }

    /// A repair would hide that a class was wrong, so it is read before.
    @Test func test_apply_reportsAWrongClass_andReadsItBeforeTheRepair() throws {
        try StoreFailureFixture.withTemporaryDirectory { root in
            let location = StoreLocation(
                groupRoot: root.appending(path: "Group", directoryHint: .isDirectory), appSupport: root.appending(path: "App")
            )
            try FileManager.default.createDirectory(at: location.storeFolder, withIntermediateDirectories: true)
            var classes: [String: FileProtectionType] = [
                "default.store": .completeUntilFirstUserAuthentication, "default.store-wal": .complete,
                "default.store-shm": .completeUnlessOpen,
            ]
            for name in classes.keys { try Data().write(to: location.storeFolder.appending(path: name)) }

            func apply() -> [FileProtection.WrongClass] {
                FileProtection.apply(to: location, readClass: { classes[$0.lastPathComponent] }, setClass: {
                    classes[$0.lastPathComponent] = .completeUntilFirstUserAuthentication
                })
            }
            #expect(apply() == [
                FileProtection.WrongClass(file: "default.store-wal", type: .complete),
                FileProtection.WrongClass(file: "default.store-shm", type: .completeUnlessOpen),
            ], "the folder has no known class here, which is not a wrong one")
            #expect(apply().isEmpty)
        }
    }
}
