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
        let root = URL(filePath: "/unused", directoryHint: .isDirectory)
        let production = StoreLocation(groupRoot: root, appSupport: root)
        let catalog = RecoveredCopyCatalog(root: URL(fileURLWithPath: "/unused"))
        #expect(catalog.storeFileName == production.storeURL.lastPathComponent)
        #expect(catalog.storeFileName == production.oldStoreURL.lastPathComponent)
    }

    // MARK: - Handled

    @Test func markHandled_createsTheManifest_forAFolderWithoutOne() async throws {
        try await RecoveredCopyFixture.with { fixture in
            try fixture.addPlaceholder("copy")
            try fixture.catalog.markHandled("copy", at: Self.date)
            #expect(try fixture.names(in: fixture.folder("copy")) == ["default.store", RecoveryManifest.fileName])
            #expect(fixture.catalog.entries().map(\.handledAt) == [Self.date])
        }
    }

    /// Every restore, export and dismissal starts the 30 days again (D-06).
    @Test func markHandled_writesTheDateAgain() async throws {
        try await RecoveredCopyFixture.with { fixture in
            try fixture.addPlaceholder("copy")
            let later = Self.date.addingTimeInterval(86_400)
            try fixture.catalog.markHandled("copy", at: Self.date)
            try fixture.catalog.markHandled("copy", at: later)
            #expect(fixture.catalog.entries().map(\.handledAt) == [later])
        }
    }

    @Test func markHandled_keepsKindAndBuild() async throws {
        try await RecoveredCopyFixture.with { fixture in
            let manifest = RecoveryManifest(kind: .snapshot, createdBuild: Self.build, handledAt: nil)
            try fixture.addPlaceholder("copy", manifest: manifest)
            try fixture.catalog.markHandled("copy", at: Self.date)
            let expected = RecoveryManifest(kind: .snapshot, createdBuild: Self.build, handledAt: Self.date)
            #expect(RecoveryManifest.read(in: fixture.folder("copy")) == expected)
        }
    }

    @Test func markHandled_throws_whenTheFolderIsReadOnly_andLeavesTheCopyUnhandled() async throws {
        try await RecoveredCopyFixture.with { fixture in
            try fixture.addPlaceholder("copy")
            try StoreFailureFixture.setReadOnly(fixture.folder("copy"))
            #expect(throws: CocoaError.self) { try fixture.catalog.markHandled("copy", at: Self.date) }
            #expect(fixture.catalog.entries().map(\.handledAt) == [nil])
        }
    }

    @Test func markHandled_throwsNotFound_forEvidence() async throws {
        try await RecoveredCopyFixture.with { fixture in
            let evidence = RecoveryManifest(kind: .evidence, createdBuild: Self.build, handledAt: nil)
            try fixture.addPlaceholder("evidence", manifest: evidence)
            #expect(throws: RecoveredCopyError.notFound) { try fixture.catalog.markHandled("evidence", at: Self.date) }
            #expect(RecoveryManifest.read(in: fixture.folder("evidence")) == evidence)
        }
    }

    /// An unhandled copy and the read marker stay, whatever their age.
    @Test func prune_deletesACopy_30DaysAfterMarkHandled_andNotBefore() async throws {
        try await RecoveredCopyFixture.with { fixture in
            try fixture.addPlaceholder("handled")
            try fixture.addPlaceholder("unhandled")
            try fixture.catalog.markHandled("handled", at: Self.date)
            try RecoveredReadMarker(root: fixture.root).begin("unhandled")
            let due = Self.date.addingTimeInterval(30 * 86_400)

            RecoveryRetention.prune(root: fixture.root, now: due.addingTimeInterval(-1), currentBuild: Self.build)
            #expect(fixture.catalog.entries().map(\.id) == ["handled", "unhandled"])
            RecoveryRetention.prune(root: fixture.root, now: due, currentBuild: Self.build)
            #expect(try fixture.names(in: fixture.root) == [RecoveredReadMarker.fileName, "unhandled"])
        }
    }

    // MARK: - Delete

    @Test func delete_removesOnlyTheListedFolder() async throws {
        try await RecoveredCopyFixture.with { fixture in
            for name in ["a", "b", "c"] { try fixture.addPlaceholder(name) }
            try fixture.catalog.delete("b")
            #expect(try fixture.names(in: fixture.root) == ["a", "c"])
        }
    }

    @Test(arguments: ["other", "..", ".", "", "/", "copy/default.store", "evidence", "stray.txt"])
    func delete_throwsNotFound_forAnUnlistedId(id: String) async throws {
        try await RecoveredCopyFixture.with { fixture in
            try fixture.addPlaceholder("copy")
            let evidence = RecoveryManifest(kind: .evidence, createdBuild: Self.build, handledAt: nil)
            try fixture.addPlaceholder("evidence", manifest: evidence)
            try Data("stray".utf8).write(to: fixture.root.appendingPathComponent("stray.txt"))
            #expect(throws: RecoveredCopyError.notFound) { try fixture.catalog.delete(id) }
            #expect(try fixture.names(in: fixture.root) == ["copy", "evidence", "stray.txt"])
            #expect(try fixture.names(in: fixture.folder("copy")) == ["default.store"])
        }
    }

    @Test func delete_throwsNotFound_forTheAbsolutePathOfACopy() async throws {
        try await RecoveredCopyFixture.with { fixture in
            try fixture.addPlaceholder("copy")
            #expect(throws: RecoveredCopyError.notFound) { try fixture.catalog.delete(fixture.folder("copy").path) }
            #expect(try fixture.names(in: fixture.root) == ["copy"])
        }
    }

    @Test func delete_clearsTheMarkerOfTheCopy() async throws {
        try await RecoveredCopyFixture.with { fixture in
            let marker = RecoveredReadMarker(root: fixture.root)
            for name in ["a", "b"] {
                try fixture.addPlaceholder(name)
                try marker.begin(name)
            }
            try fixture.catalog.delete("a")
            #expect(marker.interruptedReads() == ["b"])
            try fixture.catalog.delete("b")
            #expect(try fixture.names(in: fixture.root).isEmpty)
        }
    }

    @Test func delete_throws_andKeepsTheCopy_whenTheFolderCannotBeRemoved() async throws {
        try await RecoveredCopyFixture.with { fixture in
            try fixture.addPlaceholder("copy")
            var ops = StoreFileOps.live
            ops.remove = { _ in throw CocoaError(.fileWriteNoPermission) }
            #expect(throws: CocoaError.self) { try RecoveredCopyCatalog(root: fixture.root, ops: ops).delete("copy") }
            #expect(fixture.catalog.entries().map(\.id) == ["copy"])
        }
    }
}
