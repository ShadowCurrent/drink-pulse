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

    /// A store item that did not have the class of `setUntilFirstUnlock`.
    struct WrongClass: Equatable {
        /// The name without its folder. Each one is a constant of this app.
        let file: String
        let type: FileProtectionType
    }

    /// Nil when there is no such file, and in the Simulator, which reports no class.
    static func currentClass(of url: URL) -> FileProtectionType? {
        // `try?`: the caller only reports it, and a failure reads like a missing value.
        (try? FileManager.default.attributesOfItem(atPath: url.path))?[.protectionKey] as? FileProtectionType
    }

    /// Gives the class of `setUntilFirstUnlock` to the store folder, each store file, the state file, the lock
    /// and the marker, as far as they exist. An atomic write makes a new file, so call it after the last one.
    /// Logs and returns what was wrong before, because the repair hides it from everything that looks later.
    @discardableResult
    static func apply(
        to location: StoreLocation, readClass: (URL) -> FileProtectionType? = currentClass,
        setClass: (URL) -> Void = setUntilFirstUnlock
    ) -> [WrongClass] {
        let items = [location.storeFolder] + StoreFileSet(storeURL: location.storeURL).allURLs
            + [StoreStateFile.url(forStore: location.storeURL), location.lockURL, location.markerURL]
        let present = items.filter { FileManager.default.fileExists(atPath: $0.path) }
        let wrong = present.compactMap { item -> WrongClass? in
            guard let type = readClass(item), type != .completeUntilFirstUserAuthentication else { return nil }
            return WrongClass(file: item.lastPathComponent, type: type)
        }
        for item in wrong {
            log.error("Wrong protection class: \(item.file, privacy: .public), \(item.type.rawValue, privacy: .public)")
        }
        present.forEach(setClass)
        return wrong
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
