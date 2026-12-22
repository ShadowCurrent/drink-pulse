import SwiftUI

/// The last result of an action, first on the screen.
struct RecoveredStatusSection: View {
    let status: RecoveredStatus

    var body: some View {
        Section { RecoveredStatusLabel(status: status) }
    }
}

#Preview {
    Form {
        RecoveredStatusSection(status: RecoveredStatus(kind: .success, text: "Backup saved."))
        RecoveredStatusSection(status: RecoveredStatus(kind: .failure, text: RecoveredDataText.restoreFailed))
    }
}
