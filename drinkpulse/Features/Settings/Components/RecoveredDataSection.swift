import SwiftUI

/// The first section of Settings while a copy waits for the user (D-05). One row per copy.
struct RecoveredDataSection: View {
    @Environment(\.recoveredData) private var model

    var body: some View {
        if let copies = model?.unhandled, !copies.isEmpty {
            Section {
                ForEach(copies) { copy in
                    RecoveredCopyRow(copy).accessibilityIdentifier("settings.recoveredData")
                }
            } header: {
                Text(String(localized: "recovered.title")).foregroundStyle(Color.dpSecondaryText)
            } footer: {
                Text(String(localized: "recovered.section.footer")).foregroundStyle(Color.dpSecondaryText)
            }
        }
    }
}

/// Without copies there is no section; the rows have their own preview in `RecoveredCopyRow`.
#Preview { NavigationStack { Form { RecoveredDataSection() } } }
