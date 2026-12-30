import Foundation
import SwiftData
import Testing
@testable import drinkpulse

/// A private recovery root with one folder per requested copy, plus a private scratch root
/// (plan 15-01). Every value is synthetic; the host app's own folders are never touched.
@MainActor
struct RecoveredCopyFixture {

    /// A store of one shipped schema version, written by the frozen seeds.
    enum Seed: String, CaseIterable, Sendable, CustomTestStringConvertible {
        case v1, v2, v3, v4, v5, v6, v7

        /// The versions whose rows have a stored uuid.
        nonisolated static let withStoredUUIDs: [Seed] = [.v2, .v3, .v4, .v5, .v6, .v7]

        var testDescription: String { rawValue }

        @MainActor func write(to url: URL) throws {
            switch self {
            case .v1: _ = try MigrationFixtures.seedV1Store(at: url)
            case .v2: _ = try MigrationFixtures.seedV2Store(at: url)
            case .v3: _ = try MigrationFixtures.seedV3Store(at: url)
            case .v4: _ = try MigrationFixtures.seedV4Store(at: url)
            case .v5: _ = try MigrationFixtures.seedV5Store(at: url)
            case .v6: _ = try MigrationFixtures.seedV6Store(at: url)
            case .v7: _ = try MigrationFixtures.seedV7Store(at: url)
            }
        }

        /// The uuids of the two seeded drinks; nil for the first schema, which stores none.
        var drinkUUIDs: Set<UUID>? {
            switch self {
            case .v1: nil
            case .v2: [MigrationFixtures.v2Seed.linked.uuid, MigrationFixtures.v2Seed.plain.uuid]
            case .v3: [MigrationFixtures.v3Seed.linked.uuid, MigrationFixtures.v3Seed.plain.uuid]
            case .v4: [MigrationFixtures.v4Seed.linked.uuid, MigrationFixtures.v4Seed.plain.uuid]
            case .v5: [V5Seed.linked.uuid, V5Seed.plain.uuid]
            case .v6: [V6Seed.records.linked.uuid, V6Seed.records.plain.uuid]
            case .v7: [V7Seed.records.linked.uuid, V7Seed.records.plain.uuid]
            }
        }
    }

    static let storeFileName = "default.store"
    static let plentyOfSpace: Int64 = 100_000_000_000

    let root: URL
    let scratchRoot: URL

    var catalog: RecoveredCopyCatalog { RecoveredCopyCatalog(root: root) }

    static func with(_ body: (RecoveredCopyFixture) async throws -> Void) async throws {
        let directory = FileManager.default.temporaryDirectory
            .appendingPathComponent("recovered-copy-\(UUID().uuidString)", isDirectory: true)
        let fixture = RecoveredCopyFixture(
            root: directory.appendingPathComponent("RecoveredStores", isDirectory: true),
            scratchRoot: directory.appendingPathComponent("tmp", isDirectory: true)
        )
        defer { StoreFailureFixture.restorePermissionsThenRemove(directory) }
        for folder in [fixture.root, fixture.scratchRoot] {
            try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        }
        try await body(fixture)
    }

    func folder(_ name: String) -> URL { root.appendingPathComponent(name, isDirectory: true) }

    /// Creates the folder `name`, lets `write` build the store in it and waits until the store is
    /// closed, so its bytes no longer change.
    @discardableResult
    func addCopy(_ name: String, write: (URL) throws -> Void) throws -> URL {
        try FileManager.default.createDirectory(at: folder(name), withIntermediateDirectories: true)
        let storeURL = folder(name).appendingPathComponent(Self.storeFileName)
        try autoreleasepool { try write(storeURL) }
        try StoreFailureFixture.waitForWalCheckpoint(of: storeURL)
        return storeURL
    }

    @discardableResult
    func addCopy(_ name: String, seed: Seed) throws -> URL {
        try addCopy(name) { try seed.write(to: $0) }
    }

    /// A folder whose main store file is only a placeholder, for tests that never open it.
    func addPlaceholder(_ name: String, manifest: RecoveryManifest? = nil) throws {
        try addCopy(name) { try Data("placeholder".utf8).write(to: $0) }
        try manifest?.write(to: folder(name))
    }

    func read(_ storeURL: URL, ops: StoreFileOps = .live) throws -> RecoveredRecords {
        try RecoveredCopyReader.read(
            storeURL: storeURL, scratchRoot: scratchRoot, available: Self.plentyOfSpace, ops: ops
        )
    }

    /// The error a read of `storeURL` ends with, or nil when it returned.
    func readError(
        _ storeURL: URL, available: Int64? = plentyOfSpace, ops: StoreFileOps = .live
    ) -> RecoveredCopyReadError? {
        do {
            _ = try RecoveredCopyReader.read(
                storeURL: storeURL, scratchRoot: scratchRoot, available: available, ops: ops
            )
            return nil
        } catch {
            return error
        }
    }

    func names(in folder: URL) throws -> [String] {
        try FileManager.default.contentsOfDirectory(atPath: folder.path).sorted()
    }

    /// The bytes of every file directly inside `folder`, by name.
    func bytes(in folder: URL) throws -> [String: Data] {
        try names(in: folder).reduce(into: [:]) { $0[$1] = try Data(contentsOf: folder.appendingPathComponent($1)) }
    }
}
