import Foundation
import CoreTransferable
import UniformTypeIdentifiers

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
    /// One item per present store file, all sharing one `StoreCopyExport-<hex>` folder.
    static func items(
        for storeURL: URL, ops: StoreFileOps = .live, tempRoot: URL = FileManager.default.temporaryDirectory
    ) -> [StoreFileCopyItem] {
        let folder = tempRoot.appendingPathComponent("StoreCopyExport-\(PreMigrationBackup.shortID())", isDirectory: true)
        return StoreFileSet(storeURL: storeURL).presentFiles(using: ops)
            .map { StoreFileCopyItem(sourceURL: $0, exportFolder: folder) }
    }

    /// Removes the shared export folder of `items` in one call.
    static func cleanUp(_ items: [StoreFileCopyItem]) {
        for folder in Set(items.map(\.exportFolder)) {
            // Best effort: the folder lives in the temp directory, which the system also purges.
            try? FileManager.default.removeItem(at: folder)
        }
    }
}
