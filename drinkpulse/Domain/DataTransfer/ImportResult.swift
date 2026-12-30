import Foundation

/// What an import did. The first three count drinks only.
struct ImportResult {
    let imported: Int
    let skipped:  Int
    let failed:   Int
    let errors:   [String]
    var templatesImported = 0
    var templatesSkipped  = 0
    var templatesFailed   = 0
}
