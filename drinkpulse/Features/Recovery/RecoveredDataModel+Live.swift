import Foundation

extension RecoveredDataModel {
    /// The model of the app. A UI test always gets a temporary folder, so it never reaches the
    /// recovered copies of the installed app. Nothing is read before `start()`.
    static func live() -> RecoveredDataModel {
        let root = UITestSeed.isActive ? UITestSeed.recoveryRoot : StoreBootstrap.defaultRecoveryRoot()
        guard let root else { return RecoveredDataModel(catalog: nil, loader: nil) }
        let catalog = RecoveredCopyCatalog(root: root)
        return RecoveredDataModel(
            catalog: catalog,
            loader: RecoveredCopyLoader(marker: RecoveredReadMarker(root: root)) { id in
                try RecoveredCopyReader.read(
                    storeURL: try catalog.storeURL(for: id),
                    available: SystemStorageCapacity().availableForImportantUsage(at: root)
                )
            }
        )
    }
}
