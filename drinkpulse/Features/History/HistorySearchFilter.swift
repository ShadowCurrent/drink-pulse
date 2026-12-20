import Foundation
import SwiftData

/// Which empty state the search results show when nothing matches.
enum HistorySearchEmptyState: Equatable, Sendable {
    case noMatches
    case unnamedHasNoName
}

/// Maps the History search text and scope to the events it shows.
///
/// Two steps: `predicate` narrows the fetch by scope in the store (a text query fetches named
/// events only), and `apply(to:)` keeps the events whose `customName` matches the text by the
/// `SearchTextMatcher` rules (case, diacritics, spelled-out umlauts, locale). The text match runs
/// in memory: a SwiftData predicate cannot call the matcher. An empty-string `customName`
/// (possible after import) counts as unnamed.
struct HistorySearchFilter: Equatable, Sendable {
    let query: String
    let scope: HistorySearchScope

    init(text: String, scope: HistorySearchScope) {
        self.query = text.trimmingCharacters(in: .whitespacesAndNewlines)
        self.scope = scope
    }

    var isActive: Bool { !query.isEmpty || scope != .all }

    var emptyState: HistorySearchEmptyState {
        scope == .unnamed && !query.isEmpty ? .unnamedHasNoName : .noMatches
    }

    /// The store side: the scope, plus "named only" for a text query. Fetch with it, then
    /// `apply(to:)` the result.
    var predicate: Predicate<ConsumptionEvent> {
        switch (scope, query.isEmpty) {
        case (.all, true):
            return #Predicate<ConsumptionEvent> { _ in true }
        case (.all, false), (.named, _):
            return #Predicate<ConsumptionEvent> { event in
                event.customName != nil && event.customName != ""
            }
        case (.unnamed, true):
            return #Predicate<ConsumptionEvent> { event in
                event.customName == nil || event.customName == ""
            }
        case (.unnamed, false):
            return #Predicate<ConsumptionEvent> { _ in false }
        }
    }

    /// Whether `event`'s name matches the text. Every event matches an empty query.
    func matches(_ event: ConsumptionEvent) -> Bool {
        guard !query.isEmpty else { return true }
        guard let name = event.customName else { return false }
        return SearchTextMatcher.matches(name, query: query)
    }

    /// The events whose name matches the text, in their order. Each distinct name is matched once.
    func apply(to events: [ConsumptionEvent]) -> [ConsumptionEvent] {
        guard !query.isEmpty else { return events }
        var known: [String: Bool] = [:]
        return events.filter { event in
            guard let name = event.customName else { return false }
            if let result = known[name] { return result }
            let result = SearchTextMatcher.matches(name, query: query)
            known[name] = result
            return result
        }
    }
}
