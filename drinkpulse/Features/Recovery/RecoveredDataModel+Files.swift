import Foundation

extension RecoveredDataModel {
    func prepareExport(_ id: String) -> BackupExport? { nil }
    func exportEnded(_ id: String, leftOut: Int, result: Result<URL, any Error>?) {}
    func prepareFileCopy(_ id: String) -> [StoreFileCopyItem]? { nil }
    func fileCopyEnded(_ id: String, items: [StoreFileCopyItem], result: Result<[URL], any Error>?) {}
    func dismiss(_ id: String) -> Bool { false }
    func delete(_ id: String) -> Bool { false }
    func retry(_ id: String) async {}
}
