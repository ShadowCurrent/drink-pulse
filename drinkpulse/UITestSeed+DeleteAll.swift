import Foundation

/// Which step of Delete All Data a UI test forces to fail (audit M1 alert tests).
enum UITestDeleteAllFailure: String, Sendable {
    /// The store save throws: nothing is deleted and the error alert shows.
    case store
    /// Every Health sample lookup throws: app data is deleted and the Health warning shows.
    case health
    /// A recovered copy cannot be removed in the first run.
    case copies
    /// `health` and `copies`.
    case both

    nonisolated var failsHealth: Bool { self == .health || self == .both }
    nonisolated var failsCopies: Bool { self == .copies || self == .both }
}

/// Error thrown by the forced Delete All Data failures. Carries no user data.
struct UITestForcedDeleteAllFailure: Error {}

#if DEBUG
extension UITestSeed {
    /// Test hook: `-dp_uitest_deleteall_failure <store|health|copies|both>`, honored only with `-dp_uitest`.
    nonisolated static let deleteAllFailure: UITestDeleteAllFailure? = {
        guard isActive else { return nil }
        let args = ProcessInfo.processInfo.arguments
        guard let idx = args.firstIndex(of: "-dp_uitest_deleteall_failure"),
              args.indices.contains(idx + 1)
        else { return nil }
        return UITestDeleteAllFailure(rawValue: args[idx + 1].lowercased())
    }()

    /// Test hook: `-dp_uitest_deleteall_slow YES`. Each Health lookup of a delete takes four seconds.
    nonisolated static let slowsDeleteAll: Bool = {
        guard isActive else { return false }
        let args = ProcessInfo.processInfo.arguments
        guard let idx = args.firstIndex(of: "-dp_uitest_deleteall_slow"), args.indices.contains(idx + 1)
        else { return false }
        return args[idx + 1].uppercased() == "YES"
    }()

    /// The backup root of a UI test: a temporary folder, so Delete All Data never reaches the
    /// backups of the installed app. Nil outside of a UI test.
    static let backupRoot: URL? = {
        guard isActive else { return nil }
        // The backup that a launch over real files makes before its migration.
        if let storeMove { return storeMove.backupRoot }
        return FileManager.default.temporaryDirectory
            .appendingPathComponent("UITestPreMigrationBackups", isDirectory: true)
    }()

    /// Called between the save and the removal of the folders. For `copies` and `both`, the first
    /// call puts a folder without write permission into the recovery root, which keeps its file and
    /// so cannot be removed. The next call gives the permission back, so a second delete succeeds;
    /// the next launch does the same (`recoveryRoot`).
    static func deleteAllDidSave() {
        guard deleteAllFailure?.failsCopies == true, let recoveryRoot else { return }
        let fm = FileManager.default
        let folder = recoveryRoot.appendingPathComponent("not-removable", isDirectory: true)
        do {
            if fm.fileExists(atPath: folder.path) {
                try fm.setAttributes([.posixPermissions: 0o755], ofItemAtPath: folder.path)
            } else {
                try fm.createDirectory(at: folder, withIntermediateDirectories: true)
                try Data().write(to: folder.appendingPathComponent("file"))
                try fm.setAttributes([.posixPermissions: 0o555], ofItemAtPath: folder.path)
            }
        } catch {
            assertionFailure("The UI-test folder could not be prepared")
        }
    }
}
#else
extension UITestSeed {
    nonisolated static let deleteAllFailure: UITestDeleteAllFailure? = nil
    nonisolated static let slowsDeleteAll = false
    static let backupRoot: URL? = nil
    static func deleteAllDidSave() {}
}
#endif
