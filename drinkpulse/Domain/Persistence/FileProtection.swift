import Foundation
import OSLog

private nonisolated let log = Logger(subsystem: "com.drinkpulse.app", category: "persistence")

/// Carries the live store's data-protection class to a copied file (research A2:
/// `copyItem` may not preserve it). Never touches the exclude-from-backup value (D-15).
nonisolated enum FileProtection {
    static func copy(from source: URL?, to destination: URL) {
        guard let source,
              let protection = (try? FileManager.default.attributesOfItem(atPath: source.path))?[.protectionKey]
        else { return }
        do {
            try FileManager.default.setAttributes([.protectionKey: protection], ofItemAtPath: destination.path)
        } catch {
            // Not fatal: the file keeps the container default class. Category only (REC-15).
            log.error("Protection class copy failed")
        }
    }

    /// Gives the class of `setUntilFirstUnlock` to the store folder, each store file, the state file, the lock
    /// and the marker, as far as they exist. An atomic write makes a new file, so call it after the last one.
    static func apply(to location: StoreLocation, setClass: (URL) -> Void = setUntilFirstUnlock) {
        let items = [location.storeFolder] + StoreFileSet(storeURL: location.storeURL).allURLs
            + [StoreStateFile.url(forStore: location.storeURL), location.lockURL, location.markerURL]
        items.filter { FileManager.default.fileExists(atPath: $0.path) }.forEach(setClass)
    }

    /// Readable from the first unlock after a start of the device, also while it is locked later: the class
    /// of every store file (ADR 0025).
    static func setUntilFirstUnlock(_ url: URL) {
        do {
            try FileManager.default.setAttributes(
                [.protectionKey: FileProtectionType.completeUntilFirstUserAuthentication], ofItemAtPath: url.path
            )
        } catch {
            // Not fatal: the item keeps the container default class.
            log.error("Protection class not set: \(String(describing: type(of: error)), privacy: .public)")
        }
    }
}
