import Foundation

/// The file in the App Group that carries the summary from the app to the widget, and nothing else. The
/// history stays in the app's own container. Foundation only, because this file is also compiled into
/// the extension.
nonisolated struct WidgetSummaryFile: Sendable {
    static let appGroupID = "group.com.haniewicz.drinkpulse"

    enum ReadResult: Equatable {
        case summary(WidgetSummary)
        /// No usable file: none was written, it is damaged, or another version of the app wrote it.
        case missing
        /// There may be a file, but it cannot be opened now, as on a locked iPhone.
        case unreadable
    }

    let url: URL

    init(url: URL) {
        self.url = url
    }

    /// Nil when the App Group container is not available.
    static func shared() -> WidgetSummaryFile? {
        FileManager.default.containerURL(forSecurityApplicationGroupIdentifier: appGroupID)
            .map { WidgetSummaryFile(url: $0.appending(path: "widget-summary.json")) }
    }

    func read() -> ReadResult {
        let data: Data
        do {
            data = try Data(contentsOf: url)
        } catch CocoaError.fileReadNoSuchFile {
            return .missing
        } catch {
            // Not `fileExists`: it also says false when the folder cannot be searched.
            return .unreadable
        }
        // The version first and on its own, because another version can have other fields. `try?`: why a
        // file cannot be decoded does not matter, the app writes a new one.
        guard let header = try? JSONDecoder().decode(Header.self, from: data),
              header.version == WidgetSummary.currentVersion,
              let summary = try? JSONDecoder().decode(WidgetSummary.self, from: data)
        else { return .missing }
        return .summary(summary)
    }

    func write(_ summary: WidgetSummary) throws {
        try JSONEncoder().encode(summary).write(to: url, options: [.atomic, .completeFileProtection])
        // After every write, because an atomic write makes a new file without this flag.
        var values = URLResourceValues()
        values.isExcludedFromBackup = true
        var file = url
        do {
            try file.setResourceValues(values)
        } catch {
            // Better no file than one that goes into a backup. `try?`: the first error says more.
            try? FileManager.default.removeItem(at: url)
            throw error
        }
    }

    /// No error when there is no file.
    func remove() throws {
        do {
            try FileManager.default.removeItem(at: url)
        } catch CocoaError.fileNoSuchFile {
            return
        }
    }

    private struct Header: Decodable {
        var version: Int
    }
}
