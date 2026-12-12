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
    /// Test hook: `-dp_uitest_force_store_failure <YES|unknown|lowspace|cannotopen|migrationfailed|corrupt|locked>`,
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

    private static func argument(after flag: String) -> String? {
        let args = ProcessInfo.processInfo.arguments
        guard let idx = args.firstIndex(of: flag), args.indices.contains(idx + 1) else { return nil }
        return args[idx + 1]
    }

    /// A temp file of fixed non-PII bytes so "Save a copy" has an item to export.
    private static func syntheticCorruptStore() -> URL? {
        let folder = FileManager.default.temporaryDirectory.appendingPathComponent("UITestCorruptStore", isDirectory: true)
        let url = folder.appendingPathComponent("default.store")
        do {
            try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
            try Data("not a database".utf8).write(to: url)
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
}

extension View {
    func uiTestOpenURLOverride() -> some View { self }
}
#endif
