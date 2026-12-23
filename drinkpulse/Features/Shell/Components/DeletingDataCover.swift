import SwiftUI

/// Covers the whole app while Delete All Data runs: a drink logged now would be deleted too, and the
/// result belongs to the screen the delete started on. It takes every touch at once and shows itself
/// only after a moment, so a short delete does not flash.
struct DeletingDataCover: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var isVisible = false

    var body: some View {
        ZStack {
            Color.clear.contentShape(Rectangle())
            ProgressView {
                Text(String(localized: "settings.data.deleteAll.progress"))
                    .foregroundStyle(Color.primary)
                    .multilineTextAlignment(.center)
            }
            .controlSize(.large)
            .padding()
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background(.regularMaterial)
            .opacity(isVisible ? 1 : 0)
        }
        .ignoresSafeArea()
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(String(localized: "settings.data.deleteAll.progress"))
        .accessibilityIdentifier("deleteAll.progress")
        .task {
            do { try await Task.sleep(for: .milliseconds(300)) } catch { return }
            withMotion(reduceMotion: reduceMotion) { isVisible = true }
        }
    }
}

#Preview {
    List(0..<20, id: \.self) { Text(verbatim: "Row \($0)") }
        .overlay { DeletingDataCover() }
}
