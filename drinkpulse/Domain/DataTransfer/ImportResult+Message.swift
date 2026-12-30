import Foundation

extension ImportResult {
    /// The text of the alert after an import, one line per count above 0. "0 imported" stays when no
    /// template was in the file: the alert then has to say that nothing came in.
    var message: String {
        let templates = [
            (templatesImported, String(localized: "settings.data.result.templatesImported \(templatesImported)")),
            (templatesSkipped, String(localized: "settings.data.result.templatesSkipped \(templatesSkipped)")),
            (templatesFailed, String(localized: "settings.data.result.templatesFailed \(templatesFailed)")),
        ].filter { $0.0 > 0 }
        var lines: [String] = []
        if imported > 0 || templates.isEmpty {
            lines.append(String(format: String(localized: "settings.data.result.imported"), imported))
        }
        if skipped > 0 { lines.append(String(format: String(localized: "settings.data.result.skipped"), skipped)) }
        if failed > 0 { lines.append(String(format: String(localized: "settings.data.result.failed"), failed)) }
        return (lines + templates.map(\.1)).joined(separator: "\n")
    }
}
