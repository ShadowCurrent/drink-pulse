import Foundation
import OSLog

private nonisolated let log = Logger(subsystem: "com.drinkpulse.app", category: "persistence")

/// Free space on the store's volume for data the app needs to function (REC-16, D-05).
/// `nil` means the value could not be read.
nonisolated protocol StorageCapacityProviding: Sendable {
    func availableForImportantUsage(at url: URL) -> Int64?
}

/// System adapter. Apple source (Xcode DocumentationSearch, 2026-12-12):
/// `URLResourceValues.volumeAvailableCapacityForImportantUsage` (`Int64?`) and the article
/// "Checking Volume Storage Capacity" (important usage = resources the app needs to function).
nonisolated struct SystemStorageCapacity: StorageCapacityProviding {
    func availableForImportantUsage(at url: URL) -> Int64? {
        do {
            return try url.resourceValues(forKeys: [.volumeAvailableCapacityForImportantUsageKey])
                .volumeAvailableCapacityForImportantUsage
        } catch {
            log.error("Volume capacity unreadable")
            return nil
        }
    }
}
