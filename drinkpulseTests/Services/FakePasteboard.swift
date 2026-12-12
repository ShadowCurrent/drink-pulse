import Foundation
@testable import drinkpulse

/// Records every string written to the pasteboard.
@MainActor
final class FakePasteboard: PasteboardWriting {
    private(set) var copies: [String] = []

    func copy(_ string: String) {
        copies.append(string)
    }
}
