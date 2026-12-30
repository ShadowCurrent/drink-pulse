import Testing
@testable import drinkpulse

@MainActor
struct TemplateIconsTests {

    @Test func containsEveryTypeIcon() {
        #expect(TemplateIcons.all.count == 24)
        for preset in DrinkTypePreset.all {
            #expect(TemplateIcons.all.contains(preset.icon), "\(preset.category)")
        }
    }

    @Test func noDuplicates() {
        #expect(Set(TemplateIcons.all).count == TemplateIcons.all.count)
    }

    /// A missing key reads as the key itself.
    @Test func everyIconHasAName() {
        let names = TemplateIcons.all.map(TemplateIcons.name(of:))
        for name in names {
            #expect(!name.isEmpty)
            #expect(!name.contains("templates.icon"))
        }
        #expect(Set(names).count == names.count)
        #expect(TemplateIcons.name(of: "🍺") == "Beer mug")
        #expect(TemplateIcons.name(of: "⚡️") == "Lightning bolt")
    }

    @Test func choices_offerAForeignIconFirst_andAKnownOneOnlyOnce() {
        #expect(TemplateIcons.choices(including: "🐻") == ["🐻"] + TemplateIcons.all)
        #expect(TemplateIcons.choices(including: "🍷") == TemplateIcons.all)
    }

    @Test func aForeignIcon_isSpokenAsItself() {
        #expect(TemplateIcons.name(of: "🐻") == "🐻")
    }
}
