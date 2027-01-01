import Foundation
import SwiftData

/// `-dp_uitest_store_move <seed|keep|busy>`, honored only with `-dp_uitest`: a launch over real files, through
/// the real placement and pipeline (plan 0059). The folders are inside the temporary folder of the app, never
/// the real places.
struct UITestStoreMove {
    enum Mode: String {
        /// An old store with three drinks that are only in the `-wal`. The launch moves it.
        case seed
        /// The files of the launch before.
        case keep
        /// A store in the group that needs a migration, while a "widget" holds the lock until the first
        /// attempt has failed.
        case busy
    }

    let mode: Mode
    let root: URL

    private var appSupport: URL { root.appending(path: "App", directoryHint: .isDirectory) }
    private var group: URL { root.appending(path: "Group", directoryHint: .isDirectory) }
    var location: StoreLocation { StoreLocation(groupRoot: group, appSupport: appSupport) }
    var recoveryRoot: URL { appSupport.appending(path: "RecoveredStores", directoryHint: .isDirectory) }
    var backupRoot: URL { appSupport.appending(path: "PreMigrationBackups", directoryHint: .isDirectory) }
}

#if DEBUG
extension UITestSeed {
    static let storeMove: UITestStoreMove? = {
        guard isActive, let value = argument(after: "-dp_uitest_store_move"),
              let mode = UITestStoreMove.Mode(rawValue: value.lowercased()) else { return nil }
        return UITestStoreMove(
            mode: mode, root: .temporaryDirectory.appending(path: "UITestStoreMove", directoryHint: .isDirectory)
        )
    }()
}

extension UITestStoreMove {
    static let drinkNames = ["Made-up Lager", "Made-up Stout", "Made-up Cider"]
    private static var isPrepared = false
    private static var widgetLock: StoreLock?

    func open(schema: Schema, protectedData: any ProtectedDataProviding) async throws -> ModelContainer {
        if !Self.isPrepared {
            try prepare()
            Self.isPrepared = true
        }
        // The first attempt fails, and then the widget is done.
        defer {
            Self.widgetLock?.release()
            Self.widgetLock = nil
        }
        var pipeline = StoreOpenPipeline.production(
            schema: schema, protectedData: protectedData, location: location, appSupport: appSupport,
            backupRoot: backupRoot, recoveryRoot: recoveryRoot
        )
        if mode == .busy { pipeline.placement.openLockTimeout = .milliseconds(500) }
        return try await pipeline.open()
    }

    private func prepare() throws {
        guard mode != .keep else { return }
        let files = FileManager.default
        if files.fileExists(atPath: root.path) { try files.removeItem(at: root) }
        let work = root.appending(path: "Work", directoryHint: .isDirectory)
        for folder in [appSupport, group, work] {
            try files.createDirectory(at: folder, withIntermediateDirectories: true)
        }
        if mode == .seed {
            try makeStore(
                Schema([DrinkTemplate.self, ConsumptionEvent.self, UserProfile.self]), in: work,
                copyTo: appSupport, fill: insertDrinks
            )
        } else {
            try files.createDirectory(at: location.storeFolder, withIntermediateDirectories: true)
            try makeStore(Schema(versionedSchema: SchemaV6.self), in: work, copyTo: location.storeFolder, fill: insertV6Drinks)
            Self.widgetLock = try StoreLock.tryAcquire(.shared, at: location.lockURL, creating: true)
        }
        try files.removeItem(at: work)
    }

    /// Closing a store writes the `-wal` into the main file, so the files are copied while it is open, as a
    /// killed app leaves them.
    private func makeStore(
        _ schema: Schema, in work: URL, copyTo target: URL, fill: (ModelContext) -> Void
    ) throws {
        try autoreleasepool {
            let url = work.appending(path: "default.store", directoryHint: .notDirectory)
            let container = try ModelContainer(
                for: schema, configurations: [ModelConfiguration(schema: schema, url: url, cloudKitDatabase: .none)]
            )
            fill(container.mainContext)
            try container.mainContext.save()
            try withExtendedLifetime(container) {
                for name in try FileManager.default.contentsOfDirectory(atPath: work.path) {
                    try FileManager.default.copyItem(at: work.appending(path: name), to: target.appending(path: name))
                }
            }
        }
    }

    /// `-dp_uitest_store_move_extra <n>` adds unnamed drinks, so that a test with kills has a longer move.
    private func insertDrinks(into context: ModelContext) {
        context.insert(UserProfile(bodyWeightKg: 80, biologicalSex: .male))
        let extra = UITestSeed.argument(after: "-dp_uitest_store_move_extra").flatMap(Int.init) ?? 0
        let names = Self.drinkNames + Array(repeating: nil, count: extra)
        for (index, name) in names.enumerated() {
            let drink = ConsumptionEvent(
                consumptionDate: .now.addingTimeInterval(-60 * Double(index + 1)), volumeMl: 330 + Double(index % 50),
                abv: 0.05, category: .beer, icon: "🍺"
            )
            drink.customName = name
            context.insert(drink)
        }
    }

    private func insertV6Drinks(into context: ModelContext) {
        let profile = SchemaV6.UserProfile()
        profile.bodyWeightKg = 80
        context.insert(profile)
        for (index, name) in Self.drinkNames.enumerated() {
            let drink = SchemaV6.ConsumptionEvent()
            drink.consumptionDate = .now.addingTimeInterval(-60 * Double(index + 1))
            drink.creationDate = drink.consumptionDate
            drink.volumeMl = 330
            drink.abv = 0.05
            drink.icon = "🍺"
            drink.customName = name
            context.insert(drink)
        }
    }
}
#else
extension UITestSeed {
    static let storeMove: UITestStoreMove? = nil
}

extension UITestStoreMove {
    /// Unreachable in Release: `storeMove` is nil.
    func open(schema: Schema, protectedData: any ProtectedDataProviding) async throws -> ModelContainer {
        throw StartupError(diagnosis: .unknown, diagnostics: .empty, storeURL: nil)
    }
}
#endif
