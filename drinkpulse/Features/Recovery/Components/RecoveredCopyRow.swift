import SwiftUI

/// The link to the screen of one copy. An unhandled copy names what it holds; a handled one is
/// quiet and says when it is deleted (D-07).
struct RecoveredCopyRow: View {
    let entry: RecoveredCopyEntry
    let content: RecoveredCopyContent

    private let text = RecoveredDataText()

    var body: some View {
        NavigationLink(value: RecoveredDataRoute.copy(entry.id)) {
            VStack(alignment: .leading, spacing: 4) {
                Text(title)
                if let detail {
                    Text(detail.shown)
                        .font(.subheadline)
                        .foregroundStyle(Color.dpSecondaryText)
                        .accessibilityLabel(detail.spoken)
                }
            }
        }
    }

    private var isHandled: Bool { entry.handledAt != nil }

    private var title: String { isHandled ? String(localized: "recovered.title") : text.title(of: content) }

    private var detail: RecoveredLine? {
        guard isHandled else { return text.detail(of: content, setAsideAt: entry.setAsideAt) }
        return text.quietDetail(of: content, deletedAfter: entry.deletedAfter).map { RecoveredLine(shown: $0, spoken: $0) }
    }
}

extension RecoveredCopyRow {
    /// Nil while the content of the copy is not known.
    init?(_ copy: RecoveredCopyState) {
        guard let content = copy.content else { return nil }
        self.init(entry: copy.entry, content: content)
    }
}

#if DEBUG
#Preview {
    let entry = RecoveredCopyEntry(id: "copy", setAsideAt: .now, handledAt: nil)
    let handled = RecoveredCopyEntry(id: "handled", setAsideAt: .now, handledAt: .now)
    let empty = RecoveredRecords(events: [], templates: [], profile: nil, hasStoredIdentity: true)
    NavigationStack {
        Form {
            RecoveredCopyRow(entry: entry, content: .readable(empty))
            RecoveredCopyRow(entry: entry, content: .unreadable)
            RecoveredCopyRow(entry: handled, content: .unreadable)
        }
    }
}
#endif
