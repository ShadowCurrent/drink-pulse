import Foundation

/// Identifies the installed app build: `CFBundleVersion` plus the main executable's
/// modification time in whole milliseconds (D-08). Two installs of the same bundle version
/// (for example an Xcode re-install) differ by the executable time.
///
/// Research A1: that an Xcode device re-install changes the modification date is assumed;
/// the owner confirms it on device (plan 14-05). If it does not, a failed migration stays
/// blocked until `CFBundleVersion` changes.
nonisolated struct BuildIdentity: Codable, Equatable, Sendable {
    var bundleVersion: String
    var executableModifiedMillis: Int64

    /// The running build. Missing values become `"unknown"` / `0`.
    static func current(bundle: Bundle = .main, fileManager: FileManager = .default) -> BuildIdentity {
        let version = bundle.object(forInfoDictionaryKey: "CFBundleVersion") as? String ?? "unknown"
        var millis: Int64 = 0
        if let path = bundle.executableURL?.path,
           let date = (try? fileManager.attributesOfItem(atPath: path))?[.modificationDate] as? Date {
            millis = Int64((date.timeIntervalSince1970 * 1000).rounded())
        }
        return BuildIdentity(bundleVersion: version, executableModifiedMillis: millis)
    }
}
