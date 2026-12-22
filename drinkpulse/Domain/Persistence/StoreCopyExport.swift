import Foundation
import CoreTransferable
import UniformTypeIdentifiers
import OSLog

private nonisolated let log = Logger(subsystem: "com.drinkpulse.app", category: "persistence")

/// One store file for "Save a copy to Files" (D-09). The exporter only ever receives a
/// temporary copy inside `exportFolder`, never the live store URL. The copies are sensitive
/// health data: callers remove them with `StoreCopyExport.cleanUp(_:)`.
nonisolated struct StoreFileCopyItem: Transferable, Equatable, Sendable {
    let sourceURL: URL
    let exportFolder: URL

    static var transferRepresentation: some TransferRepresentation {
        // No system type describes a SQLite store file; `.data` with the original file name.
        FileRepresentation(exportedContentType: .data) { item in
            SentTransferredFile(try item.makeCopy())
        }
        .suggestedFileName { $0.sourceURL.lastPathComponent }
    }

    /// Copies the source into the export folder, replacing an older copy of the same name.
    func makeCopy() throws -> URL {
        let fm = FileManager.default
        try fm.createDirectory(at: exportFolder, withIntermediateDirectories: true)
        let copy = exportFolder.appendingPathComponent(sourceURL.lastPathComponent)
        if fm.fileExists(atPath: copy.path) { try fm.removeItem(at: copy) }
        try fm.copyItem(at: sourceURL, to: copy)
        FileProtection.copy(from: sourceURL, to: copy)
        return copy
    }
}

nonisolated enum StoreCopyExport {
    /// `RecoveredScratch.sweep` finds leftover folders by it.
    static let folderPrefix = "StoreCopyExport-"

    /// One item per present store file, all sharing one `StoreCopyExport-<hex>` folder.
    static func items(
        for storeURL: URL, ops: StoreFileOps = .live, tempRoot: URL = FileManager.default.temporaryDirectory
    ) -> [StoreFileCopyItem] {
        let folder = tempRoot.appendingPathComponent(folderPrefix + PreMigrationBackup.shortID(), isDirectory: true)
        return StoreFileSet(storeURL: storeURL).presentFiles(using: ops)
            .map { StoreFileCopyItem(sourceURL: $0, exportFolder: folder) }
    }

    /// Makes every temporary copy before the exporter is shown; false when one cannot be made.
    /// SwiftUI only logs an item it cannot load and presents the exporter without that file
    /// (measured on iOS 27.3), so the failure has to be found first.
    static func prepare(_ items: [StoreFileCopyItem]) -> Bool {
        guard !items.isEmpty else { return false }
        do {
            for item in items { _ = try item.makeCopy() }
            return true
        } catch {
            log.error("Store copy for export failed")
            return false
        }
    }

    /// Removes the shared export folder of `items` in one call.
    static func cleanUp(_ items: [StoreFileCopyItem]) {
        for folder in Set(items.map(\.exportFolder)) {
            // Best effort: the folder lives in the temp directory, which the system also purges.
            try? FileManager.default.removeItem(at: folder)
        }
    }
}
