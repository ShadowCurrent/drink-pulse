import Foundation
import Testing
@testable import drinkpulse

/// Plan 15-01: which folders under the recovery root are copies the user can act on.
@MainActor
struct RecoveredCopyCatalogTests {

    private static let build = BuildIdentity(bundleVersion: "1", executableModifiedMillis: 1_000)
    /// 2026-11-09 12:34:56 UTC.
    nonisolated private static let date = Date(timeIntervalSince1970: 1_794_227_696)

    @Test func entries_listsNewestFirst_andUndatedLast() async throws {
        try await RecoveredCopyFixture.with { fixture in
            for name in ["b-undated", "2026-11-09T12-34-56Z", "a-undated", "2026-12-01T08-00-00Z-1a2b3c4d"] {
                try fixture.addPlaceholder(name)
            }
            #expect(fixture.catalog.entries().map(\.id) == [
                "2026-12-01T08-00-00Z-1a2b3c4d", "2026-11-09T12-34-56Z", "a-undated", "b-undated"
            ])
        }
    }

    /// `StoreBootstrap.recoverStore` writes the suffix in upper case, `PreMigrationBackup.shortID` in lower case.
    @Test(arguments: [
        ("2026-11-09T12-34-56Z-1a2b3c4d", date), ("2026-11-09T12-34-56Z-1A2B3C4D", date),
        ("2026-11-09T12-34-56Z", date), ("my copy", nil), ("2026-13-45T12-34-56Z", nil),
        ("2026-11-09T12-34-56Z-other", nil)
    ] as [(String, Date?)])
    func entries_parsesTheDateOfAllThreeNameForms(name: String, expected: Date?) async throws {
        try await RecoveredCopyFixture.with { fixture in
            try fixture.addPlaceholder(name)
            #expect(fixture.catalog.entries().map(\.id) == [name])
            #expect(fixture.catalog.entries().first?.setAsideAt == expected)
        }
    }

    @Test func entries_skipsEvidence_strayFiles_andFoldersWithoutAMainStore() async throws {
        try await RecoveredCopyFixture.with { fixture in
            try fixture.addPlaceholder("2026-11-09T12-34-56Z")
            // Evidence is known by its manifest alone, so its folder carries a snapshot's name here.
            let evidence = RecoveryManifest(kind: .evidence, createdBuild: Self.build, handledAt: nil)
            try fixture.addPlaceholder("2026-11-10T12-34-56Z", manifest: evidence)
            try fixture.addPlaceholder("2026-11-11T12-34-56Z-evidence-1a2b3c4d")
            try Data("stray".utf8).write(to: fixture.root.appendingPathComponent("stray.txt"))
            try FileManager.default.createDirectory(at: fixture.folder("empty"), withIntermediateDirectories: true)

            #expect(fixture.catalog.entries().map(\.id) == [
                "2026-11-09T12-34-56Z", "2026-11-11T12-34-56Z-evidence-1a2b3c4d"
            ])
        }
    }

    @Test func entries_isEmpty_whenTheRootIsMissing() async throws {
        try await RecoveredCopyFixture.with { fixture in
            let missing = fixture.root.appendingPathComponent("missing", isDirectory: true)
            #expect(RecoveredCopyCatalog(root: missing).entries().isEmpty)
        }
    }

    @Test func entries_isEmpty_whenTheRootCannotBeListed() async throws {
        try await RecoveredCopyFixture.with { fixture in
            try fixture.addPlaceholder("2026-11-09T12-34-56Z")
            var ops = StoreFileOps.live
            ops.listDirectory = { _ in throw CocoaError(.fileReadNoPermission) }
            #expect(RecoveredCopyCatalog(root: fixture.root, ops: ops).entries().isEmpty)
        }
    }

    @Test func entries_carryTheHandledDate_andTheDeletionDate() async throws {
        try await RecoveredCopyFixture.with { fixture in
            try fixture.addPlaceholder("b", manifest: RecoveryManifest(kind: .snapshot, createdBuild: nil, handledAt: Self.date))
            try fixture.addPlaceholder("c")
            let entries = fixture.catalog.entries()
            #expect(entries.map(\.handledAt) == [Self.date, nil])
            #expect(entries.map(\.deletedAfter) == [Self.date.addingTimeInterval(30 * 86_400), nil])
        }
    }

    // MARK: - Paths

    @Test func storeURL_isTheMainStoreOfAListedCopy() async throws {
        try await RecoveredCopyFixture.with { fixture in
            try fixture.addPlaceholder("copy")
            let url = try fixture.catalog.storeURL(for: "copy")
            #expect(url == fixture.folder("copy").appendingPathComponent(RecoveredCopyFixture.storeFileName))
        }
    }

    @Test(arguments: ["other", "..", "", "/etc", "copy/../copy"])
    func storeURL_throwsNotFound_forAnUnlistedId(id: String) async throws {
        try await RecoveredCopyFixture.with { fixture in
            try fixture.addPlaceholder("copy")
            #expect(throws: RecoveredCopyError.notFound) { try fixture.catalog.storeURL(for: id) }
        }
    }

    /// A recovered folder holds the live store's files under their own names.
    @Test func defaultStoreFileName_isTheProductionStoreName() {
        let production = StoreBootstrap.productionConfiguration(schema: MigrationFixtures.liveSchema())
        let catalog = RecoveredCopyCatalog(root: URL(fileURLWithPath: "/unused"))
        #expect(catalog.storeFileName == production.url.lastPathComponent)
    }
}
