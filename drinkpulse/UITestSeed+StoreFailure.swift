import SwiftUI

/// What the `openURL` override answers in UI tests (`-dp_uitest_open_url`).
enum UITestOpenURLMode: String, Sendable {
    /// `.discarded`: the caller sees `false`, as with no mail app (D-12 fallback).
    case discard
    /// `.handled`: the caller sees `true` and nothing leaves the app.
    case capture
}

#if DEBUG
extension UITestSeed {
    /// Test hook: `-dp_uitest_force_store_failure <YES|unknown|lowspace|cannotopen|migrationfailed|corrupt|corruptunreadable|locked>`,
    /// honored only with `-dp_uitest`. `YES` keeps the older tests on the unknown variant.
    static let forcedStartupError: StartupError? = {
        guard isActive, let value = argument(after: "-dp_uitest_force_store_failure")?.lowercased() else { return nil }
        let diagnosis: StoreDiagnosis
        var storeURL: URL?
        switch value {
        case "yes", "unknown": diagnosis = .unknown
        case "lowspace": diagnosis = .lowSpace(neededMB: 120)
        case "cannotopen": diagnosis = .cannotOpenWithThisVersion(.unknownDataStoreSchema)
        case "migrationfailed": diagnosis = .cannotOpenWithThisVersion(.migrationFailed)
        case "corrupt":
            diagnosis = .corrupt(.badHeader)
            storeURL = syntheticCorruptStore()
        case "corruptunreadable":
            diagnosis = .corrupt(.badHeader)
            storeURL = syntheticCorruptStore(readable: false)
        case "locked": diagnosis = .locked
        default: return nil
        }
        return StartupError(diagnosis: diagnosis, diagnostics: .empty, storeURL: storeURL)
    }()

    /// Test hook: `-dp_uitest_open_url <discard|capture>`, honored only with `-dp_uitest`.
    static let openURLMode: UITestOpenURLMode? = {
        guard isActive, let value = argument(after: "-dp_uitest_open_url") else { return nil }
        return UITestOpenURLMode(rawValue: value.lowercased())
    }()

    /// Test hook: `-dp_uitest_app_store_id <digits>`, honored only with `-dp_uitest`.
    static let appStoreIDOverride: String? = {
        guard isActive else { return nil }
        return argument(after: "-dp_uitest_app_store_id")
    }()

    /// Test hook: `-dp_uitest_template_save_failure YES`, honored only with `-dp_uitest`. The save of a drink
    /// logged with "Save as Template" throws.
    static let failsTemplateSave: Bool = {
        guard isActive else { return false }
        return argument(after: "-dp_uitest_template_save_failure")?.uppercased() == "YES"
    }()

    nonisolated static func argument(after flag: String) -> String? {
        let args = ProcessInfo.processInfo.arguments
        guard let idx = args.firstIndex(of: flag), args.indices.contains(idx + 1) else { return nil }
        return args[idx + 1]
    }

    /// Temp store files of fixed non-PII bytes so "Save a copy" has an item to export. Without read
    /// permission the main file is present but cannot be copied, so the real export fails.
    private static func syntheticCorruptStore(readable: Bool = true) -> URL? {
        let folder = FileManager.default.temporaryDirectory
            .appendingPathComponent(readable ? "UITestCorruptStore" : "UITestUnreadableStore", isDirectory: true)
        let url = folder.appendingPathComponent("default.store")
        do {
            // An unreadable file left by an earlier run cannot be overwritten, only removed.
            if FileManager.default.fileExists(atPath: folder.path) { try FileManager.default.removeItem(at: folder) }
            try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
            for suffix in StoreFileSet.suffixes {
                try Data("not a database".utf8).write(to: URL(fileURLWithPath: url.path + suffix))
            }
            if !readable { try FileManager.default.setAttributes([.posixPermissions: 0], ofItemAtPath: url.path) }
            return url
        } catch {
            return nil
        }
    }
}

extension View {
    /// Replaces the environment `openURL` action while a UI test asks for it.
    @ViewBuilder
    func uiTestOpenURLOverride() -> some View {
        if let mode = UITestSeed.openURLMode {
            environment(\.openURL, OpenURLAction { _ in mode == .discard ? .discarded : .handled })
        } else {
            self
        }
    }
}
#else
extension UITestSeed {
    static let forcedStartupError: StartupError? = nil
    static let openURLMode: UITestOpenURLMode? = nil
    static let appStoreIDOverride: String? = nil
    static let failsTemplateSave = false
}

extension View {
    func uiTestOpenURLOverride() -> some View { self }
}
#endif
