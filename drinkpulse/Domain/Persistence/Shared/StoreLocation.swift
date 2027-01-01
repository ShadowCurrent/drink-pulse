import Foundation

/// Where the store and the files around it live (ADR 0025). Only URLs: nothing here touches a file.
nonisolated struct StoreLocation: Sendable {
    private let groupRoot: URL
    private let appSupport: URL

    init(groupRoot: URL, appSupport: URL) {
        self.groupRoot = groupRoot
        self.appSupport = appSupport
    }

    /// Nil when the App Group or Application Support is not available.
    static func production() -> StoreLocation? {
        let files = FileManager.default
        guard let group = files.containerURL(forSecurityApplicationGroupIdentifier: WidgetSummaryFile.appGroupID),
              let appSupport = files.urls(for: .applicationSupportDirectory, in: .userDomainMask).first
        else { return nil }
        return StoreLocation(groupRoot: group, appSupport: appSupport)
    }

    // MARK: - In the App Group

    var storeFolder: URL { groupRoot.appending(path: "Store", directoryHint: .isDirectory) }
    var storeURL: URL { storeFolder.appending(path: "default.store", directoryHint: .notDirectory) }
    var lockURL: URL { groupRoot.appending(path: "store.lock", directoryHint: .notDirectory) }
    var markerURL: URL { groupRoot.appending(path: "store-ready.json", directoryHint: .notDirectory) }

    // MARK: - In Application Support

    // Of use in the app only: the widget has an Application Support of its own.

    var oldStoreURL: URL { appSupport.appending(path: "default.store", directoryHint: .notDirectory) }
    /// The app looks for the receipt next to the old store too, when there is no App Group.
    static let receiptName = "store-move.json"
    var receiptURL: URL { appSupport.appending(path: Self.receiptName, directoryHint: .notDirectory) }
}
