import Foundation
import SwiftData
@testable import drinkpulse

// Per-category recipes and the public helpers plan 12-03 and the Phase 14 classifier tests reuse
// to build variants (half-size cut, sidecar-free truncation, read-only directory with or without
// sidecars). Each recipe writes only into the fixture directory it is given; every value is
// synthetic.
extension StoreFailureFixture {

    /// Number of bytes in the garbage fixture's main file.
    static let garbageByteCount = 4096
    /// Size the truncated fixture's main file is cut to (inside the 100-byte SQLite header).
    static let truncatedByteCount = 100
    /// Events seeded into stores whose WAL size matters (truncated, mainWithoutWal).
    static let largeEventCount = 200
    /// Events seeded into every other valid store.
    static let smallEventCount = 5

    /// Builds the fixture for `category` inside `directory` (which must already exist).
    static func make(_ category: StoreFailureCategory, in directory: URL) throws -> Fixture {
        let storeURL = directory.appendingPathComponent(storeFileName)
        var sourceWalBytes: Int?
        switch category {
        case .garbage:
            try writeGarbage(to: storeURL)
        case .empty:
            guard FileManager.default.createFile(atPath: storeURL.path, contents: Data()) else {
                throw BuildError.seedFailed
            }
        case .truncated:
            try seedValidStore(at: storeURL, events: largeEventCount)
            try truncate(storeURL, toBytes: truncatedByteCount)
            try keepSidecarsForMalformedProbe(of: storeURL)
        case .unreadable:
            try seedValidStore(at: storeURL, events: smallEventCount)
            try FileManager.default.setAttributes([.posixPermissions: 0o000], ofItemAtPath: storeURL.path)
        case .readOnlyDirectory:
            // RESEARCH case 5c (store without sidecars, directory 0o555). Cases 5a and 5b are
            // built by plan 12-03 with the helpers below.
            try seedValidStore(at: storeURL, events: smallEventCount)
            try removeSidecars(of: storeURL)
            try setReadOnly(directory)
        case .unknownModelVersion:
            // A valid V5 store; `open(_:)` reads it with a plan that stops at V4.
            try seedValidStore(at: storeURL, events: smallEventCount)
        case .storeNewerThanApp:
            try seedNewerThanAppStore(at: storeURL)
        case .mainWithoutWal:
            sourceWalBytes = try copyMainWhileWalIsLive(into: directory, to: storeURL)
        }
        return Fixture(directory: directory, storeURL: storeURL, category: category, sourceWalBytes: sourceWalBytes)
    }

    // MARK: - Public helpers

    /// Seeds a valid V5 store with one profile, one template and `events` events, then releases
    /// the container so the store is closed (and its WAL checkpointed) on return.
    ///
    /// Releasing the container does not checkpoint synchronously: in parallel scoped runs on the
    /// iOS 27.2 simulator a 200-event seed still had a 94-99 KB `-wal` right after return, then
    /// the close emptied it shortly after. So the container is released inside an autorelease
    /// pool (Apple's pattern for making sure a persistent container is deallocated, SwiftData
    /// "Syncing model data across a person's devices") and the seed then waits until the `-wal`
    /// is empty, so every row is in the main file on return.
    static func seedValidStore(at url: URL, events: Int) throws {
        try autoreleasepool {
            _ = try makeSeededContainer(at: url, events: events)
        }
        try waitForWalCheckpoint(of: url)
    }

    /// Waits until the store's `-wal` is empty or absent, polling every 20 ms for at most
    /// `timeout` seconds; throws `walNotCheckpointedAfterRelease` when it never empties.
    static func waitForWalCheckpoint(of url: URL, timeout: TimeInterval = 10) throws {
        let wal = sidecarURL(url, suffix: "-wal")
        let deadline = Date().addingTimeInterval(timeout)
        while let bytes = fileSize(wal), bytes > 0 {
            guard Date() < deadline else { throw BuildError.walNotCheckpointedAfterRelease }
            Thread.sleep(forTimeInterval: 0.02)
        }
    }

    /// Cuts the file at `url` to exactly `bytes` bytes.
    static func truncate(_ url: URL, toBytes bytes: Int) throws {
        let handle = try FileHandle(forWritingTo: url)
        do {
            try handle.truncate(atOffset: UInt64(bytes))
        } catch {
            // The truncate error is the one worth reporting; a close failure here adds nothing.
            try? handle.close()
            throw error
        }
        try handle.close()
    }

    /// Removes the store's `-wal` and `-shm` when present.
    static func removeSidecars(of url: URL) throws {
        for suffix in ["-wal", "-shm"] {
            let sidecar = sidecarURL(url, suffix: suffix)
            if FileManager.default.fileExists(atPath: sidecar.path) {
                try FileManager.default.removeItem(at: sidecar)
            }
        }
    }

    /// Makes `directory` read-only (0o555). `with(_:_:)` restores it before removal.
    static func setReadOnly(_ directory: URL) throws {
        try FileManager.default.setAttributes([.posixPermissions: 0o555], ofItemAtPath: directory.path)
    }

    /// The sidecar next to `url`, for example `Fixture.sqlite-wal` for suffix `-wal`.
    static func sidecarURL(_ url: URL, suffix: String) -> URL {
        url.deletingLastPathComponent().appendingPathComponent(url.lastPathComponent + suffix)
    }

    /// Size in bytes of the item at `url`, or nil when it does not exist.
    static func fileSize(_ url: URL) -> Int? {
        guard FileManager.default.fileExists(atPath: url.path) else { return nil }
        return (try? FileManager.default.attributesOfItem(atPath: url.path))?[.size] as? Int
    }

    // MARK: - Recipes

    /// A deterministic 4096-byte pattern (byte `i` is `i % 251`), no sidecars. No random source,
    /// so every run sees the same bytes.
    private static func writeGarbage(to url: URL) throws {
        let bytes = Data((0..<garbageByteCount).map { UInt8($0 % 251) })
        try bytes.write(to: url)
    }

    /// Keeps the `-shm` and an empty `-wal` beside a truncated main file, so the read-only probe
    /// reaches rc 11 (malformed) rather than rc 14 (cannot open) (RESEARCH probe table).
    private static func keepSidecarsForMalformedProbe(of url: URL) throws {
        guard FileManager.default.fileExists(atPath: sidecarURL(url, suffix: "-shm").path) else {
            throw BuildError.seedFailed
        }
        let wal = sidecarURL(url, suffix: "-wal")
        if FileManager.default.fileExists(atPath: wal.path) {
            try truncate(wal, toBytes: 0)
        } else if !FileManager.default.createFile(atPath: wal.path, contents: Data()) {
            throw BuildError.seedFailed
        }
    }

    /// Seeds 200 events in `directory/source/` and copies ONLY the main file to `storeURL` while
    /// the seeding container is alive, so the copy misses everything still in the `-wal`.
    /// Returns the source `-wal` size measured at copy time.
    private static func copyMainWhileWalIsLive(into directory: URL, to storeURL: URL) throws -> Int {
        let sourceDirectory = directory.appendingPathComponent("source", isDirectory: true)
        try FileManager.default.createDirectory(at: sourceDirectory, withIntermediateDirectories: true)
        let sourceURL = sourceDirectory.appendingPathComponent(storeFileName)
        let container = try makeSeededContainer(at: sourceURL, events: largeEventCount)
        // Without the lifetime extension ARC may release the container after its last use, which
        // checkpoints the WAL into the main file and makes the copy complete (RESEARCH Pitfall 1).
        return try withExtendedLifetime(container) {
            guard let walBytes = fileSize(sidecarURL(sourceURL, suffix: "-wal")), walBytes > 0 else {
                throw BuildError.walCheckpointedBeforeCopy
            }
            try FileManager.default.copyItem(at: sourceURL, to: storeURL)
            return walBytes
        }
    }

    /// Writes a store through the unversioned `Schema(SchemaV99.models)`, so it looks like a
    /// store written by a newer production build (production opens with an unversioned schema).
    /// Follows the same release-and-checkpoint protocol as `seedValidStore`, so the fixture is
    /// opened only after the seeding container is gone and the `-wal` is empty.
    private static func seedNewerThanAppStore(at url: URL) throws {
        try autoreleasepool {
            let schema = Schema(SchemaV99.models)
            let container = try ModelContainer(for: schema, configurations: [ModelConfiguration(schema: schema, url: url)])
            let context = container.mainContext
            let profile = SchemaV99.UserProfile()
            profile.bodyWeightKg = 72
            let template = SchemaV99.DrinkTemplate()
            template.name = "Synthetic Lager"
            template.defaultVolumeMl = 500
            template.abv = 0.05
            context.insert(profile)
            context.insert(template)
            for index in 0..<smallEventCount {
                let event = SchemaV99.ConsumptionEvent()
                event.consumptionDate = syntheticDate(index)
                event.creationDate = syntheticDate(index)
                event.volumeMl = 330
                event.abv = 0.05
                event.template = template
                event.futureNote = "synthetic"
                context.insert(event)
            }
            try context.save()
        }
        try waitForWalCheckpoint(of: url)
    }

    /// Builds a V5 container at `url` with synthetic rows and returns it alive. Plan 12-03 uses it
    /// for variants that need a live `-wal` (keep the result in `withExtendedLifetime`).
    ///
    /// `SchemaV5` currently points at the live model classes; Phase 17 retargets this seed to the
    /// frozen `SchemaV5` snapshot (RESEARCH Pitfall 6).
    static func makeSeededContainer(at url: URL, events: Int) throws -> ModelContainer {
        let schema = Schema(versionedSchema: SchemaV5.self)
        let container = try ModelContainer(for: schema, configurations: [ModelConfiguration(schema: schema, url: url)])
        let context = container.mainContext
        let template = DrinkTemplate(
            name: "Synthetic Lager", category: .beer, defaultVolumeMl: 500, abv: 0.05,
            icon: "mug.fill", colorHex: "#F5A623"
        )
        context.insert(UserProfile(bodyWeightKg: 72, biologicalSex: .female))
        context.insert(template)
        for index in 0..<events {
            context.insert(ConsumptionEvent(
                consumptionDate: syntheticDate(index), volumeMl: 330, abv: 0.05,
                category: .beer, icon: "🍺", template: index.isMultiple(of: 2) ? template : nil
            ))
        }
        try context.save()
        return container
    }

    private static func syntheticDate(_ index: Int) -> Date {
        Date(timeIntervalSince1970: 1_700_000_000 + Double(index) * 60)
    }
}
