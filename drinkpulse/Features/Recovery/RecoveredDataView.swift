import SwiftData
import SwiftUI

/// The pushed screen of one recovered copy, in every state (REC-08 to REC-10). It connects the
/// model with the views that render plain values.
struct RecoveredDataView: View {
    let id: String

    @Environment(\.recoveredData) private var model
    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Query private var profiles: [UserProfile]
    @State private var hasAppeared = false

    private var copy: RecoveredCopyState? { model?.state(id) }

    var body: some View {
        content
            .navigationTitle(String(localized: "recovered.title"))
            .navigationBarTitleDisplayMode(.inline)
            .onAppear(perform: appear)
            .onDisappear { model?.screenDisappeared(id) }
            // The copy became readable while its screen was open.
            .onChange(of: copy?.needsPreview) { _, needed in if needed == true { refresh() } }
            // The profile sheet or an import changed what a restore would do.
            .onChange(of: profiles.isEmpty) { refresh() }
            .sensoryFeedback(trigger: copy?.result) { old, new in old == nil && new != nil ? .success : nil }
    }

    @ViewBuilder private var content: some View {
        if let copy, let shown = RecoveredDataForm.Content(copy) {
            RecoveredDataForm(content: shown, restore: restore)
        } else {
            RecoveredLoadingView()
        }
    }

    private func appear() {
        guard model?.screenAppeared(id, isNew: !hasAppeared, in: context) == true else { return dismiss() }
        hasAppeared = true
    }

    private func refresh() { model?.refreshPreview(id, in: context) }

    private func restore() {
        withMotion(reduceMotion: reduceMotion) {
            _ = model?.restore(id, in: context, reduceMotion: reduceMotion)
        }
    }
}
