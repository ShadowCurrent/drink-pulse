import SwiftUI

/// The question whether the restored drinks go to Apple Health, under the summary (D-14). A section
/// and not a dialog, which would cover the summary.
struct RecoveredHealthSection: View {
    let state: RecoveredHealthState
    let add: () -> Void
    let decline: () -> Void

    var body: some View {
        if state != .hidden { Section { rows } }
    }

    @ViewBuilder private var rows: some View {
        switch state {
        case .hidden: EmptyView()
        case .offered:
            Text(String(localized: "recovered.health.question"))
            Button(String(localized: "recovered.health.add"), action: add)
                .accessibilityIdentifier("recovered.health.add")
            Button(String(localized: "recovered.health.notNow"), action: decline)
                .accessibilityIdentifier("recovered.health.notNow")
        case .writing:
            HStack(spacing: 8) {
                ProgressView().accessibilityHidden(true)
                Text(String(localized: "recovered.health.inProgress"))
            }
        case .added:
            result(.success, RecoveredDataText.healthAdded)
        case .incomplete:
            result(.failure, RecoveredDataText.healthIncomplete)
            Button(String(localized: "recovered.action.retry"), action: add)
                .accessibilityIdentifier("recovered.health.retry")
        }
    }

    private func result(_ kind: RecoveredStatus.Kind, _ text: String) -> some View {
        RecoveredStatusLabel(status: RecoveredStatus(kind: kind, text: text), identifier: "recovered.health.status")
    }
}

@MainActor
private func everyState() -> some View {
    Form {
        Group {
            RecoveredHealthSection(state: .offered([]), add: {}, decline: {})
            RecoveredHealthSection(state: .writing, add: {}, decline: {})
            RecoveredHealthSection(state: .added, add: {}, decline: {})
            RecoveredHealthSection(state: .incomplete([]), add: {}, decline: {})
        }
        .brandRowBackground()
    }
    .brandListBackground()
}

#Preview("Every state") { everyState() }

#Preview("Every state, Dark") { everyState().preferredColorScheme(.dark) }

#Preview("Every state, AX5") { everyState().dynamicTypeSize(.accessibility5) }
