import Foundation
import Testing
@testable import drinkpulse

/// Pins the protection class of the widgets in the built extension. With a stricter class WidgetKit drops the
/// content whenever a widget leaves the screen, and it is empty for a moment after each return (ADR 0026). No entry
/// means the default of WidgetKit, protection until the first unlock.
struct WidgetEntitlementsTests {

    @Test func widgetExtension_keepsItsContent_whenTheWidgetLeavesTheScreen() throws {
        let entitlements = try Self.entitlements()
        #expect(entitlements["com.apple.security.application-groups"] != nil)
        #expect(entitlements["com.apple.developer.default-data-protection"] == nil)
    }

    /// In the simulator the linker puts the entitlements into the executable as a property list.
    private static func entitlements() throws -> [String: Any] {
        let plugIns = try #require(Bundle.main.builtInPlugInsURL)
        let bundle = try #require(Bundle(url: plugIns.appending(path: "DrinkPulseWidgetsExtension.appex")))
        let data = try Data(contentsOf: #require(bundle.executableURL))
        let key = try #require(data.range(of: Data("com.apple.security.application-groups".utf8)))
        let start = try #require(data.range(of: Data("<?xml".utf8), options: .backwards,
                                            in: data.startIndex..<key.lowerBound))
        let end = try #require(data.range(of: Data("</plist>".utf8), in: key.upperBound..<data.endIndex))
        let list = data.subdata(in: start.lowerBound..<end.upperBound)
        return try #require(PropertyListSerialization.propertyList(from: list, format: nil) as? [String: Any])
    }
}
