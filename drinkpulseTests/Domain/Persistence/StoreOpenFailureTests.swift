import Testing
import Foundation
import SwiftData
@testable import drinkpulse

/// Tracer for Phase 14 (REC-01, REC-02, D-14): a store-open failure is reported as a typed
/// `StartupError` and never moves, renames or deletes a store file.
@MainActor
struct StoreOpenFailureTests {

    @Test func newerStore_throwsCannotOpenWithThisVersion_andLeavesFilesUntouched() throws {
        try StoreFailureFixture.with(.storeNewerThanApp) { fixture in
            let before = try Self.storeBytes(of: fixture.storeURL)
            let rootCountBefore = Self.recoveryRootEntryCount()

            let error = Self.openError(fixture.storeURL)

            #expect(error?.variant == .cannotOpenWithThisVersion)
            #expect(error?.diagnostics.diagnosis == .cannotOpenWithThisVersion(.unknownDataStoreSchema))
            #expect(try Self.storeBytes(of: fixture.storeURL) == before)
            #expect(Self.recoveryRootEntryCount() == rootCountBefore)
        }
    }

    @Test func newerStore_openedTwice_throwsSameVariant_andFilesStayByteIdentical() throws {
        try StoreFailureFixture.with(.storeNewerThanApp) { fixture in
            let before = try Self.storeBytes(of: fixture.storeURL)
            for _ in 0..<2 {
                #expect(Self.openError(fixture.storeURL)?.variant == .cannotOpenWithThisVersion)
                #expect(try Self.storeBytes(of: fixture.storeURL) == before)
            }
        }
    }

    // MARK: - Helpers

    /// Opens `storeURL` through the production `makeContainer`; returns the thrown
    /// `StartupError`, or nil when the open succeeded or threw anything else.
    static func openError(_ storeURL: URL) -> StartupError? {
        let schema = MigrationFixtures.liveSchema()
        do {
            _ = try StoreBootstrap.makeContainer(
                schema: schema, configuration: ModelConfiguration(schema: schema, url: storeURL)
            )
            return nil
        } catch {
            return error as? StartupError
        }
    }

    /// The store's file set as a failed open must leave it: the bytes of the main file and of
    /// the `-wal`, plus the size of the `-shm`, keyed by suffix.
    ///
    /// The `-shm` is compared by size only. It is SQLite's shared-memory WAL index, rebuilt from
    /// the main file and the `-wal`, and the open attempt inside `ModelContainer` rewrites it
    /// even when the open fails (measured 2026-12-12: main and `-wal` byte-identical, `-shm`
    /// same size, different bytes). That write is SQLite's, not the app's, and holds no data.
    static func storeBytes(of storeURL: URL) throws -> [String: Data] {
        var result: [String: Data] = [:]
        for suffix in ["", "-wal", "-shm"] {
            let url = storeURL.deletingPathExtension()
                .appendingPathExtension(storeURL.pathExtension + suffix)
            guard FileManager.default.fileExists(atPath: url.path) else { continue }
            if suffix == "-shm" {
                let size = try FileManager.default.attributesOfItem(atPath: url.path)[.size] as? Int ?? -1
                result[suffix] = Data("size:\(size)".utf8)
            } else {
                result[suffix] = try Data(contentsOf: url)
            }
        }
        return result
    }

    /// Entry count under the production recovery root; 0 when the folder does not exist.
    static func recoveryRootEntryCount() -> Int {
        guard let root = StoreBootstrap.defaultRecoveryRoot() else { return 0 }
        return (try? FileManager.default.contentsOfDirectory(atPath: root.path))?.count ?? 0
    }
}
