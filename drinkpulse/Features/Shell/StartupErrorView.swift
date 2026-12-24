import SwiftUI

/// The blocking screen shown when the store cannot be opened (Phase 14, REC-15). A pure
/// renderer: every decision lives in `StartupErrorScreenModel` and `ContainerLoader`, so a
/// later redesign touches only this file (owner scope change 2026-12-11).
struct StartupErrorView: View {
    let model: StartupErrorScreenModel
    let onEvent: @MainActor (StartupErrorEvent) -> Void

    @Environment(\.openURL) private var openURL
    @State private var isExporting = false

    var body: some View {
        ScrollView {
            ContentUnavailableView {
                Label(model.title, systemImage: "exclamationmark.triangle")
            } description: {
                VStack(spacing: 8) {
                    Text(model.message)
                    if model.showsStillCouldntOpen {
                        Text(StartupErrorScreenModel.stillCouldntOpenText)
                    }
                    if model.showsExportFailed {
                        Text(StartupErrorScreenModel.exportFailedText)
                    }
                    if let address = model.supportAddressText {
                        Text(address).textSelection(.enabled)
                    }
                }
            } actions: {
                if let primary = model.primaryAction {
                    control(for: primary).buttonStyle(.borderedProminent).tint(Brand.accentFill)
                }
                ForEach(model.secondaryActions, id: \.self) { action in
                    control(for: action).buttonStyle(.bordered)
                }
            }
        }
        .fileExporter(isPresented: $isExporting, items: model.exportItems) { result in
            onEvent(model.exportEvent(for: result))
        } onCancellation: {
            onEvent(.exportFinished)
        }
    }

    @ViewBuilder
    private func control(for action: StartupErrorAction) -> some View {
        switch action {
        case .retry:
            Button { onEvent(.retry) } label: {
                if model.isRetrying { ProgressView() } else { Text(action.title) }
            }
            .disabled(model.isRetrying)
            .accessibilityLabel(action.accessibilityLabel)
            .accessibilityValue(model.isRetrying ? StartupErrorScreenModel.retryInProgressText : "")
        case .shareDiagnostics:
            ShareLink(item: model.diagnosticsText) { Text(action.title) }
                .accessibilityLabel(action.accessibilityLabel)
        case .emailDeveloper:
            Button(action.title) {
                guard let url = model.mailURL else { return }
                openURL(url) { accepted in onEvent(.mailHandoff(accepted: accepted)) }
            }
            .accessibilityLabel(action.accessibilityLabel)
        case .checkForUpdate:
            Button(action.title) {
                if let url = model.updateURL { openURL(url) }
            }
            .accessibilityLabel(action.accessibilityLabel)
        case .saveCopy:
            Button(action.title) {
                if StoreCopyExport.prepare(model.exportItems) { isExporting = true } else { onEvent(.exportFailed) }
            }
            .accessibilityLabel(action.accessibilityLabel)
        case .copyAddress:
            Button(action.title) { onEvent(.copyAddress) }
                .accessibilityLabel(action.accessibilityLabel)
        }
    }
}
