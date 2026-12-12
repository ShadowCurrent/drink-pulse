import UIKit

/// Writes plain text to the system pasteboard: "Copy address" on the blocking screen (D-12).
@MainActor
protocol PasteboardWriting {
    func copy(_ string: String)
}

/// System adapter. SwiftUI on iOS has no programmatic copy action, so this is UIKit API use
/// behind a `Services/` protocol, not a UIKit component: owner-approved option (a) in plan
/// 14-03 Task 1 (2026-12-12), same category as `SystemProtectedData`.
///
/// Apple source (Xcode DocumentationSearch, 2026-12-12): `UIPasteboard.general` and
/// `UIPasteboard.string` (UIKit, iOS 3+).
struct SystemPasteboard: PasteboardWriting {
    func copy(_ string: String) {
        UIPasteboard.general.string = string
    }
}
