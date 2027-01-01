import SwiftData
import SwiftUI

// Debug only and verbatim, like `DeveloperSection`.
#if DEBUG
/// Where the store is and how far its move into the App Group is (ADR 0025).
struct StoreStatusSection: View {
    @Environment(\.modelContext) private var modelContext
    @State private var status: StoreStatus?

    var body: some View {
        Section {
            ForEach(status?.rows ?? []) { row in
                LabeledContent {
                    Text(verbatim: row.value)
                } label: {
                    Text(verbatim: row.title)
                }
            }
            Button {
                refresh()
            } label: {
                Label {
                    Text(verbatim: "Refresh Store Status")
                } icon: {
                    Image(systemName: "arrow.clockwise")
                }
            }
            .accessibilityIdentifier("dp_dev_refresh_store_status")
            .onAppear(perform: refresh)
        } header: {
            Text(verbatim: "Store")
        } footer: {
            Text(verbatim: "Debug builds only. Read when this part appears and with Refresh.")
        }
    }

    /// A UI test has its store in memory, so the real places say nothing about it.
    private func refresh() {
        status = StoreStatus(
            location: UITestSeed.isActive ? nil : .production(),
            liveStoreURL: modelContext.container.onlyStoreURL,
            lastLockWait: ExclusiveStoreAccess.lastWait
        )
    }
}

#Preview {
    Form { StoreStatusSection() }
        .modelContainer(for: UserProfile.self, inMemory: true)
}
#endif
