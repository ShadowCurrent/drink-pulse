import Foundation
import OSLog

/// Everything that saves, dismisses or deletes a copy as a whole. An exporter runs between
/// `prepare…` and `…Ended`; meanwhile every other action of the copy is refused. Only a complete
/// export counts as handled (D-06).
extension RecoveredDataModel {

    // MARK: - Backup file of a readable copy

    /// Nil when the copy has no records or another operation runs.
    func prepareExport(_ id: String) -> BackupExport? {
        guard let records = state(id)?.records, begin(.exporting, for: id) else { return nil }
        return BackupExport(records: records, date: now())
    }

    /// `result` is nil when the user cancelled.
    func exportEnded(_ id: String, leftOut: Int, result: Result<URL, any Error>?) {
        switch result {
        case .success:
            writeHandledDate(id)
            end(id, status: RecoveredStatus(kind: .success, text: RecoveredDataText.exportSaved(leftOut: leftOut)))
        case .failure(let error) where !Self.isCancellation(error):
            end(id, failure: RecoveredDataText.exportFailed)
        case .failure, nil:
            end(id)
        }
    }

    // MARK: - Files of an unreadable copy

    /// Copies every file before the exporter opens, so that it never gets the original ones and a
    /// file that cannot be copied is found first. Nil when that failed.
    func prepareFileCopy(_ id: String) -> [StoreFileCopyItem]? {
        guard begin(.exporting, for: id) else { return nil }
        // Without a listed copy there are no items, which `prepare` reports as a failure.
        let items = (try? catalog?.storeURL(for: id)).map { StoreCopyExport.items(for: $0, tempRoot: scratchRoot) } ?? []
        guard StoreCopyExport.prepare(items) else {
            StoreCopyExport.cleanUp(items)
            end(id, failure: RecoveredDataText.filesFailed)
            return nil
        }
        return items
    }

    /// A set of store files without one of them is incomplete, so all of them must be saved.
    func fileCopyEnded(_ id: String, items: [StoreFileCopyItem], result: Result<[URL], any Error>?) {
        StoreCopyExport.cleanUp(items)
        switch result {
        case .success(let urls) where !urls.isEmpty && urls.count == items.count:
            writeHandledDate(id)
            end(id, status: RecoveredStatus(kind: .success, text: RecoveredDataText.filesSaved))
        case .failure(let error) where Self.isCancellation(error):
            end(id)
        case .success, .failure:
            end(id, failure: RecoveredDataText.filesFailed)
        case nil:
            end(id)
        }
    }

    private static func isCancellation(_ error: any Error) -> Bool {
        (error as? CocoaError)?.code == .userCancelled
    }

    // MARK: - Dismiss and delete

    /// The copy stays on disk; the 30 days start. True when the screen has to close.
    func dismiss(_ id: String) -> Bool {
        guard !isSuspended, let copy = state(id), !copy.isDeleted, copy.activity == nil else { return false }
        guard writeHandledDate(id) else {
            end(id, failure: RecoveredDataText.dismissFailed)
            return false
        }
        end(id) { $0.status = nil }
        announce(AttributedString(RecoveredDataText.dismissed))
        return true
    }

    /// True when the copy is gone and the screen has to close. The state stays until then, so the
    /// closing screen does not turn blank.
    func delete(_ id: String) -> Bool {
        guard !isSuspended, let catalog, let copy = state(id), !copy.isDeleted, copy.activity == nil,
              copy.health != .writing else { return false }
        do {
            try catalog.delete(id)
        } catch {
            Self.logger.error("Recovered copy not deleted: \(String(describing: type(of: error)), privacy: .public)")
            end(id, failure: RecoveredDataText.deleteFailed)
            return false
        }
        update(id) { $0.isDeleted = true }
        announce(AttributedString(RecoveredDataText.deleted))
        if !visibleScreens.contains(id) { forget(id) }
        return true
    }
}
