import SwiftUI
import Testing
import UIKit
@testable import drinkpulse

/// Risk palette on cards (`tone`) and on the Today hero (`heroTone`), in every appearance.
@MainActor
@Suite struct RiskToneTests {
    nonisolated static let levels = [RiskLevel.safe, .caution, .exceeded]

    @Test func test_tone_matchesPalette() {
        #expect(Self.levels.map { rgb($0.tone, .light) } == [[0x00, 0x7F, 0x65], [0xC9, 0x7A, 0x00], [0xC2, 0x18, 0x3A]])
        #expect(Self.levels.map { rgb($0.tone, .dark) } == [[0x35, 0xC9, 0xA0], [0xFF, 0xC2, 0x4A], [0xFF, 0x6B, 0x78]])
    }

    @Test(arguments: levels, Look.all)
    func test_tone_meetsGraphicContrast_onCard(_ level: RiskLevel, _ look: Look) {
        let ratio = contrastRatio(drawn(level.tone, look), drawn(Brand.surface, look))
        #expect(ratio >= 3, "\(level), \(look): \(ratio)")
    }

    /// "x over the limit" and the note counter are text in this tone.
    @Test(arguments: Look.all)
    func test_exceededTone_meetsTextContrast_onCard(_ look: Look) {
        let ratio = contrastRatio(drawn(RiskLevel.exceeded.tone, look), drawn(Brand.surface, look))
        #expect(ratio >= 4.5, "\(look): \(ratio)")
    }

    @Test(arguments: levels, Look.all)
    func test_heroTone_meetsGraphicContrast_onEveryMeshStop(_ level: RiskLevel, _ look: Look) {
        for stop in Brand.heroMesh(for: look.scheme) {
            let ratio = contrastRatio(drawn(level.heroTone, look), drawn(stop, look))
            #expect(ratio >= 3, "\(level), \(look): \(ratio)")
        }
    }
}
