import SwiftUI

/// The date for the "Today" button in iPhone Duo's vertical bar: the weekday over the day number,
/// as in the system Calendar. An image, because the system keeps text views out of that bar and
/// puts them in the top leading corner.
enum TodayDateImage {
    /// A template image, so the bar tints it for light and dark. The size is fixed, because bar
    /// buttons do not grow with Dynamic Type.
    @MainActor
    static func make(for date: Date, scale: CGFloat) -> UIImage? {
        let renderer = ImageRenderer(content: TodayDateLabel(date: date))
        renderer.scale = scale
        return renderer.uiImage?.withRenderingMode(.alwaysTemplate)
    }
}

private struct TodayDateLabel: View {
    let date: Date

    var body: some View {
        VStack(spacing: -2) {
            Text(date, format: .dateTime.weekday(.abbreviated))
                .font(.system(size: 11, weight: .semibold))
                .textCase(.uppercase)
            Text(date, format: .dateTime.day())
                .font(.system(size: 20, weight: .medium))
        }
        .lineLimit(1)
        .fixedSize()
    }
}

#Preview {
    TodayDateLabel(date: .now)
        .frame(width: 44, height: 44)
        .glassEffect(.regular, in: .circle)
        .padding()
}
