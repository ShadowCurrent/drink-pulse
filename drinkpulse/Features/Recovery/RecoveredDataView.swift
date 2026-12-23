import SwiftData
import SwiftUI

/// The pushed screen of one recovered copy, in every state (REC-08 to REC-10). It connects the
/// model with the views that render plain values.
struct RecoveredDataView: View {
    let id: String

    @Environment(\.recoveredData) private var model
    @Environment(\.modelContext) private var context
    @Environment(\.healthService) private var healthService
    @Environment(\.dismiss) private var dismiss
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Query private var profiles: [UserProfile]
    @State private var hasAppeared = false
    @State private var backup: BackupExport?
    @State private var isExportingBackup = false
    @State private var files: [StoreFileCopyItem] = []
    @State private var isSavingFiles = false

    private var copy: RecoveredCopyState? { model?.state(id) }

    var body: some View {
        content
            // Delete All Data runs in another tab: the model refuses every action until it is done.
            .disabled(model?.isSuspended == true)
            .navigationTitle(String(localized: "recovered.title"))
            .navigationBarTitleDisplayMode(.inline)
            .onAppear(perform: appear)
            .onDisappear { model?.screenDisappeared(id) }
            // The copy became readable while its screen was open.
            .onChange(of: copy?.needsPreview) { _, needed in if needed == true { refresh() } }
            // The profile sheet or an import changed what a restore would do.
            .onChange(of: profiles.isEmpty) { refresh() }
            .background { backupExporter }
            .background { fileExporter }
            .sensoryFeedback(trigger: copy?.result) { old, new in old == nil && new != nil ? .success : nil }
    }

    @ViewBuilder private var content: some View {
        if let copy, let unreadable = RecoveredUnreadableView(copy, actions: actions) {
            unreadable
        } else if let copy, let shown = RecoveredDataForm.Content(copy) {
            RecoveredDataForm(content: shown, actions: actions)
        } else {
            RecoveredLoadingView()
        }
    }

    private func appear() {
        guard model?.screenAppeared(id, isNew: !hasAppeared, in: context) == true else { return dismiss() }
        hasAppeared = true
    }

    private func refresh() { model?.refreshPreview(id, in: context) }

    // MARK: - Actions

    private var actions: RecoveredCopyActions {
        RecoveredCopyActions(
            restore: { animated { _ = $0.restore(id, in: context, health: healthService, reduceMotion: reduceMotion) } },
            addToHealth: { model?.addToHealth(id, in: context, using: healthService, reduceMotion: reduceMotion) },
            declineHealth: { animated { $0.declineHealth(id) } },
            export: {
                animated { backup = $0.prepareExport(id) }
                isExportingBackup = backup != nil
            },
            saveFiles: {
                animated { files = $0.prepareFileCopy(id) ?? [] }
                isSavingFiles = !files.isEmpty
            },
            retry: { Task { await model?.retry(id) } },
            dismiss: { close(after: { $0.dismiss(id) }) },
            delete: { close(after: { $0.delete(id) }) }
        )
    }

    private func animated(_ change: (RecoveredDataModel) -> Void) {
        guard let model else { return }
        withMotion(reduceMotion: reduceMotion) { change(model) }
    }

    /// Goes back one level when the action succeeded; otherwise the screen shows the failure.
    private func close(after action: (RecoveredDataModel) -> Bool) {
        var succeeded = false
        animated { succeeded = action($0) }
        if succeeded { dismiss() }
    }

    // MARK: - Exporters

    /// Each on its own view, because only one file dialog modifier works per view (as `DataSection`).
    private var backupExporter: some View {
        Color.clear.fileExporter(
            isPresented: $isExportingBackup, document: backup.map(BackupDocument.init), contentTypes: BackupDocument.readableContentTypes,
            defaultFilename: backup.map { ($0.fileName as NSString).deletingPathExtension },
            onCompletion: { backupEnded($0) }, onCancellation: { backupEnded(nil) }
        )
    }

    private var fileExporter: some View {
        Color.clear.fileExporter(isPresented: $isSavingFiles, items: files) { filesEnded($0) } onCancellation: {
            filesEnded(nil)
        }
    }

    private func backupEnded(_ result: Result<URL, any Error>?) {
        let leftOut = backup?.leftOutCount ?? 0
        backup = nil
        animated { $0.exportEnded(id, leftOut: leftOut, result: result) }
    }

    private func filesEnded(_ result: Result<[URL], any Error>?) {
        let items = files
        files = []
        animated { $0.fileCopyEnded(id, items: items, result: result) }
    }
}
