import SwiftUI

/// Preview models built from sample errors: enum cases only, no user data.
private enum StartupErrorPreviewModels {
    static let links = SupportLinks(supportEmail: SupportLinks.placeholderSupportEmail, appStoreID: "123456789")
    static let app = AppInfo(version: "1.5", build: "1", osVersion: "27.2.0")
    static let sampleItem = StoreFileCopyItem(
        sourceURL: URL(fileURLWithPath: "/tmp/default.store"),
        exportFolder: URL(fileURLWithPath: "/tmp/StoreCopyExport-preview")
    )

    static func model(
        _ diagnosis: StoreDiagnosis,
        state: StartupErrorScreenState = StartupErrorScreenState(),
        exportItems: [StoreFileCopyItem] = []
    ) -> StartupErrorScreenModel {
        StartupErrorScreenModel(
            error: StartupError(diagnosis: diagnosis, diagnostics: .empty, storeURL: nil),
            links: links, state: state, app: app, exportItems: exportItems
        )
    }
}

#Preview("Unknown") {
    StartupErrorView(model: StartupErrorPreviewModels.model(.unknown), onEvent: { _ in })
}

#Preview("Unknown, retry failed, no mail app") {
    StartupErrorView(
        model: StartupErrorPreviewModels.model(.unknown, state: .init(retryFailedAgain: true, mailUnavailable: true)),
        onEvent: { _ in }
    )
}

#Preview("Retrying") {
    StartupErrorView(model: StartupErrorPreviewModels.model(.unknown, state: .init(isRetrying: true)), onEvent: { _ in })
}

#Preview("Cannot open with this version") {
    StartupErrorView(model: StartupErrorPreviewModels.model(.cannotOpenWithThisVersion(.unknownDataStoreSchema)), onEvent: { _ in })
}

#Preview("Migration failed") {
    StartupErrorView(model: StartupErrorPreviewModels.model(.cannotOpenWithThisVersion(.migrationFailed)), onEvent: { _ in })
}

#Preview("Corrupt file") {
    StartupErrorView(
        model: StartupErrorPreviewModels.model(.corrupt(.badHeader), exportItems: [StartupErrorPreviewModels.sampleItem]),
        onEvent: { _ in }
    )
}

#Preview("Corrupt file, copy not saved") {
    StartupErrorView(
        model: StartupErrorPreviewModels.model(
            .corrupt(.badHeader), state: .init(exportFailed: true), exportItems: [StartupErrorPreviewModels.sampleItem]
        ),
        onEvent: { _ in }
    )
}

#Preview("Low space") {
    StartupErrorView(model: StartupErrorPreviewModels.model(.lowSpace(neededMB: 120)), onEvent: { _ in })
}

#Preview("Device locked") {
    StartupErrorView(model: StartupErrorPreviewModels.model(.locked), onEvent: { _ in })
}

#Preview("History in use") {
    StartupErrorView(model: StartupErrorPreviewModels.model(.storeBusy), onEvent: { _ in })
}
