import Foundation

extension ImportResult {
    /// The text of the alert after an import, one line per count. Only the imported drinks are named at 0.
    var message: String {
        let counts = [
            (skipped, String(localized: "settings.data.result.skipped")),
            (failed, String(localized: "settings.data.result.failed")),
            (templatesImported, String(localized: "settings.data.result.templatesImported")),
            (templatesSkipped, String(localized: "settings.data.result.templatesSkipped")),
            (templatesFailed, String(localized: "settings.data.result.templatesFailed")),
        ]
        let lines = [String(format: String(localized: "settings.data.result.imported"), imported)]
            + counts.filter { $0.0 > 0 }.map { String(format: $0.1, $0.0) }
        return lines.joined(separator: "\n")
    }
}
