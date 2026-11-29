import SwiftUI

#if DEBUG
#Preview("With data") {
    HistoryHeader(environment: .preview(container: HistorySearchPreviewData.container()))
        .ignoresSafeArea()
}

#Preview("Calendar") {
    HistoryHeader(
        environment: .preview(container: HistorySearchPreviewData.container()),
        initialSegment: .calendar
    )
    .ignoresSafeArea()
}

#Preview("Empty state") {
    HistoryHeader(environment: .preview(container: HistorySearchPreviewData.emptyContainer()))
        .ignoresSafeArea()
}
#endif
