import SwiftUI

/// Several copies at once: one row per copy that waits for the user, newest first. Each copy is
/// handled on its own screen.
struct RecoveredDataListView: View {
    @Environment(\.recoveredData) private var model
    @Environment(\.dismiss) private var dismiss
    @State private var isOnScreen = false

    var body: some View {
        Form {
            ForEach(model?.unhandled ?? []) { copy in
                RecoveredCopyRow(copy).accessibilityIdentifier("recovered.list.copy")
            }
            .brandRowBackground()
        }
        .brandListBackground()
        .navigationTitle(String(localized: "recovered.title"))
        .navigationBarTitleDisplayMode(.inline)
        // It appears as soon as a swipe back from a copy starts, and the user can cancel the swipe.
        .onAppear { isOnScreen = true }
        .onDisappear { isOnScreen = false }
        .onChange(of: isFinished, initial: true) { if isFinished { dismiss() } }
    }

    /// No copy is left, and no screen of a copy is open above this one.
    private var isFinished: Bool {
        guard let model else { return true }
        return isOnScreen && model.unhandled.isEmpty && model.visibleScreens.isEmpty
    }
}

#if DEBUG
@MainActor
private func list() -> some View {
    NavigationStack { RecoveredDataListView() }
        .environment(\.recoveredData, RecoveredDataModel(previewCopies: [
            .sample("a", drinks: 12_345), .sample("b", drinks: 0), .unreadableSample(),
        ]))
}

#Preview("Three copies") { list() }

#Preview("Three copies, Dark") { list().preferredColorScheme(.dark) }

#Preview("Three copies, AX5") { list().dynamicTypeSize(.accessibility5) }
#endif
