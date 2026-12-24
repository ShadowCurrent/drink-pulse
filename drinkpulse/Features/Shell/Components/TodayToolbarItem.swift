import SwiftUI

/// The "Today" button that returns Insights and the History calendar to the current date.
/// A horizontal bar shows the word. iPhone Duo's vertical bar takes no text-only items (they would
/// cover the large title), so there it shows today's date as an image (`TodayDateImage`).
struct TodayToolbarItem: ToolbarContent {
    let title: String
    let identifier: String
    let action: () -> Void

    var body: some ToolbarContent {
        ToolbarItem(placement: .topBarLeading) {
            Group {
                if #available(iOS 27.1, *) {
                    TodayBarButton(title: title, action: action)
                } else {
                    Button(title, action: action)
                }
            }
            .accessibilityIdentifier(identifier)
        }
    }

    /// Shown in the vertical bar only if the date image cannot be drawn.
    static let symbol = "arrow.uturn.forward"
}

/// `toolbarVerticalEdge` is `nil` wherever the system never places a vertical bar.
@available(iOS 27.1, *)
private struct TodayBarButton: View {
    @Environment(\.toolbarVerticalEdge) private var verticalEdge
    @Environment(\.displayScale) private var displayScale
    @State private var today = Date.now

    let title: String
    let action: () -> Void

    var body: some View {
        if verticalEdge == nil {
            Button(title, action: action)
        } else {
            Button(action: action) {
                Label { Text(title) } icon: { dateIcon }
            }
            .task {
                // The button can stay on screen past midnight.
                let dayChanges = NotificationCenter.default.notifications(named: .NSCalendarDayChanged).map { _ in }
                for await _ in dayChanges { today = .now }
            }
        }
    }

    private var dateIcon: Image {
        guard let image = TodayDateImage.make(for: today, scale: displayScale) else {
            return Image(systemName: TodayToolbarItem.symbol)
        }
        return Image(uiImage: image)
    }
}

#Preview {
    NavigationStack {
        Color.clear
            .navigationTitle("Preview")
            .toolbar { TodayToolbarItem(title: "Today", identifier: "preview.today") {} }
    }
}
