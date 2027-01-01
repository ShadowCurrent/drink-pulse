import Foundation
import SwiftData

/// Which recovered copies a UI test starts with.
enum UITestRecovery: String, Sendable {
    /// Six drinks (two of them in the app, three new, one with an invalid volume), a template with an
    /// invalid volume and a profile.
    case readable
    case unreadable
    /// Two readable copies and one that cannot be read.
    case several
    /// `readable`, already handled.
    case handled
    /// A store without rows.
    case empty
}

#if DEBUG
extension UITestSeed {
    /// Test hook: `-dp_uitest_recovery <readable|unreadable|several|handled|empty>`, honored only
    /// with `-dp_uitest`.
    static let recovery: UITestRecovery? = {
        guard isActive else { return nil }
        let args = ProcessInfo.processInfo.arguments
        guard let idx = args.firstIndex(of: "-dp_uitest_recovery"), args.indices.contains(idx + 1) else { return nil }
        return UITestRecovery(rawValue: args[idx + 1].lowercased())
    }()

    /// Test hook: `-dp_uitest_recovery_health_failure YES`, honored only with `-dp_uitest`. The first
    /// write of the UI-test Health store fails.
    nonisolated static let recoveryHealthFailure: Bool = {
        guard isActive else { return false }
        let args = ProcessInfo.processInfo.arguments
        guard let idx = args.firstIndex(of: "-dp_uitest_recovery_health_failure"), args.indices.contains(idx + 1)
        else { return false }
        return args[idx + 1].uppercased() == "YES"
    }()

    /// The recovery root of a UI test: a temporary folder, emptied at the first use in a launch and
    /// then filled with the requested copies. Nil outside of a UI test.
    static let recoveryRoot: URL? = {
        guard isActive else { return nil }
        // The copies that a launch over real files makes, so that Today would show them.
        if let storeMove { return storeMove.recoveryRoot }
        let root = FileManager.default.temporaryDirectory
            .appendingPathComponent("UITestRecoveredStores", isDirectory: true)
        do {
            try emptyFolder(root)
            try makeCopies(in: root)
            return root
        } catch {
            return nil
        }
    }()

    /// The uuids of the two live drinks that are in a readable copy too.
    private static let sharedIDs = [
        UUID(uuidString: "15030000-0000-4000-8000-000000000001"),
        UUID(uuidString: "15030000-0000-4000-8000-000000000002"),
    ].compactMap(\.self)

    /// Containers of the seeded copies. Kept open, so that no checkpoint changes the files while
    /// the app copies them.
    private static var seeded: [ModelContainer] = []

    /// The live drinks of a recovery test, in place of the usual single beer.
    static func seedRecoveryLiveDrinks(into context: ModelContext) {
        for (index, id) in sharedIDs.enumerated() { context.insert(drink(day: index, volumeMl: 500, id: id)) }
    }

    /// The hooks of failed deletes leave folders without write permission.
    private static func emptyFolder(_ root: URL) throws {
        let fm = FileManager.default
        if fm.fileExists(atPath: root.path) {
            for folder in [root] + (try fm.contentsOfDirectory(at: root, includingPropertiesForKeys: nil)) {
                try fm.setAttributes([.posixPermissions: 0o755], ofItemAtPath: folder.path)
            }
            try fm.removeItem(at: root)
        }
        try fm.createDirectory(at: root, withIntermediateDirectories: true)
    }

    private static func makeCopies(in root: URL) throws {
        switch recovery {
        case .readable:
            try makeReadableCopy("2026-11-09T10-00-00Z-0000000a", in: root)
        case .handled:
            let folder = try makeReadableCopy("2026-11-09T10-00-00Z-0000000a", in: root)
            try RecoveryManifest(kind: .snapshot, createdBuild: nil, handledAt: .now).write(to: folder)
        case .unreadable:
            try makeUnreadableCopy("2026-11-09T10-00-00Z-0000000a", in: root)
        case .several:
            try makeReadableCopy("2026-11-09T10-00-00Z-0000000a", in: root)
            try makeReadableCopy("2026-10-09T10-00-00Z-0000000b", in: root)
            try makeUnreadableCopy("2026-09-09T10-00-00Z-0000000c", in: root)
        case .empty:
            try makeStore("2026-11-09T10-00-00Z-0000000a", in: root) { _ in }
        case nil:
            break
        }
    }

    @discardableResult
    private static func makeReadableCopy(_ name: String, in root: URL) throws -> URL {
        try makeStore(name, in: root) { context in
            for (index, id) in sharedIDs.enumerated() { context.insert(drink(day: index, volumeMl: 500, id: id)) }
            context.insert(drink(day: 1, volumeMl: 440))
            context.insert(drink(day: 2, volumeMl: 330))
            context.insert(drink(day: 3, volumeMl: 330))
            context.insert(drink(day: 4, volumeMl: -1))
            context.insert(DrinkTemplate(name: "Lager", category: .beer, defaultVolumeMl: -1, abv: 0.05, icon: "🍺"))
            context.insert(UserProfile(bodyWeightKg: 65, biologicalSex: .female))
        }
    }

    private static func makeUnreadableCopy(_ name: String, in root: URL) throws {
        let store = try storeURL(name, in: root)
        for suffix in StoreFileSet.suffixes {
            try Data("not a database".utf8).write(to: URL(fileURLWithPath: store.path + suffix))
        }
    }

    @discardableResult
    private static func makeStore(_ name: String, in root: URL, fill: (ModelContext) -> Void) throws -> URL {
        let url = try storeURL(name, in: root)
        let container = try StoreBootstrap.openContainer(
            schema: Schema([DrinkTemplate.self, ConsumptionEvent.self, UserProfile.self]),
            configuration: ModelConfiguration(url: url, cloudKitDatabase: .none)
        )
        fill(container.mainContext)
        try container.mainContext.save()
        seeded.append(container)
        return url.deletingLastPathComponent()
    }

    private static func storeURL(_ name: String, in root: URL) throws -> URL {
        let folder = root.appendingPathComponent(name, isDirectory: true)
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        return folder.appendingPathComponent("default.store")
    }

    private static func drink(day: Int, volumeMl: Double, id: UUID = UUID()) -> ConsumptionEvent {
        let event = ConsumptionEvent(
            consumptionDate: .now.addingTimeInterval(-Double(day) * 86_400), volumeMl: volumeMl, abv: 0.05,
            category: .beer, icon: "🍺"
        )
        event.uuid = id
        return event
    }
}
#else
extension UITestSeed {
    static let recovery: UITestRecovery? = nil
    nonisolated static let recoveryHealthFailure = false
    static let recoveryRoot: URL? = nil
    static func seedRecoveryLiveDrinks(into context: ModelContext) {}
}
#endif
