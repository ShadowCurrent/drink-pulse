import Foundation
import Testing
@testable import drinkpulse

/// Plan 15-03 Task 2: the texts of 15-UI-SPEC, with a fixed region and time zone.
@MainActor
struct RecoveredDataTextTests {

    private let text = RecoveredDataText(locale: Locale(identifier: "en_GB"), timeZone: .gmt)
    private static let first = Date(timeIntervalSince1970: 1_709_456_400) // 3 March 2024, 09:00 UTC
    private static let last = Date(timeIntervalSince1970: 1_794_250_800) // 9 November 2026, 19:00 UTC
    private static let deletion = Date(timeIntervalSince1970: 1_800_529_200) // 21 January 2027, 11:00 UTC

    private static func readable(_ drinks: Int, profile: Bool = true) -> RecoveredCopyContent {
        let events = (0..<drinks).map { index in
            MergePlanTests.drink(index + 1, at: index == 0 ? first : last)
        }
        return .readable(MergePlanTests.records(events, profile: profile ? ProfileRecord(from: UserProfile()) : nil))
    }

    private static func preview(
        _ offer: RecoveredPreview.Offer, note: RecoveredPreview.ProfileNote? = nil
    ) -> RecoveredPreview {
        RecoveredPreview(
            drinks: 0, dateRange: nil, templates: 0, hasProfile: note != nil, new: 0, existing: 0, rejected: 0,
            rejectedTemplates: 0,
            offer: offer, profileNote: note
        )
    }

    private static func result(_ added: Int, skipped: Int, rejected: Int = 0, templates: Int = 0) -> RestoreResult {
        RestoreResult(
            addedDrinkIDs: (0..<added).map { _ in UUID() }, skipped: skipped, rejected: rejected,
            profileRestored: false, templatesAdded: 0, rejectedTemplates: templates
        )
    }

    // MARK: - Rows

    @Test(arguments: [(0, "Earlier Copy"), (1, "1 Drink"), (2, "2 Drinks"), (12_345, "12,345 Drinks")])
    func title_countsTheDrinks(_ count: Int, _ expected: String) {
        #expect(text.title(of: Self.readable(count)) == expected)
    }

    @Test func title_ofAnUnreadableCopy_claimsNoCause() {
        #expect(text.title(of: .unreadable) == "Copy That Can't Be Read")
    }

    @Test func detail_isTheDateRange_orTheDayItWasSetAside() {
        #expect(text.detail(of: Self.readable(2), setAsideAt: Self.last)?.shown == "3 Mar 2024 – 9 Nov 2026")
        #expect(text.detail(of: Self.readable(1), setAsideAt: Self.last)?.shown == "3 Mar 2024")
        #expect(text.detail(of: Self.readable(0), setAsideAt: Self.last)?.shown == "Set aside 9 Nov 2026")
        #expect(text.detail(of: .unreadable, setAsideAt: Self.last)?.shown == "Set aside 9 Nov 2026")
        #expect(text.detail(of: Self.readable(0), setAsideAt: nil) == nil)
        #expect(text.detail(of: .unreadable, setAsideAt: nil) == nil)
    }

    @Test func quietDetail_namesTheDeletionDate_withAfter() {
        #expect(text.quietDetail(of: Self.readable(1), deletedAfter: Self.deletion) == "1 drink. Deleted after 21 Jan 2027.")
        #expect(
            text.quietDetail(of: Self.readable(12_345), deletedAfter: Self.deletion)
                == "12,345 drinks. Deleted after 21 Jan 2027."
        )
        #expect(text.quietDetail(of: Self.readable(0), deletedAfter: Self.deletion) == "Deleted after 21 Jan 2027.")
        #expect(text.quietDetail(of: .unreadable, deletedAfter: Self.deletion) == "Can't be read. Deleted after 21 Jan 2027.")
        #expect(text.quietDetail(of: .unreadable, deletedAfter: nil) == nil)
    }

    // MARK: - Card on Today

    @Test func cardText_forOneCopy_oneWithoutDrinks_oneUnreadable_andSeveral() {
        #expect(text.cardText(for: []) == nil)
        let review = " from an earlier copy of your data. Review and restore "
        #expect(text.cardText(for: [Self.readable(1)]) == "1 drink" + review + "it.")
        #expect(text.cardText(for: [Self.readable(2)]) == "2 drinks" + review + "them.")
        #expect(text.cardText(for: [Self.readable(12_345)]) == "12,345 drinks" + review + "them.")
        #expect(text.cardText(for: [Self.readable(0)]) == "An earlier copy of your data. Review and restore it.")
        #expect(
            text.cardText(for: [.unreadable])
                == "An earlier copy of your data can't be read. See what you can do with it."
        )
        #expect(
            text.cardText(for: [Self.readable(1), .unreadable])
                == "2 earlier copies of your data. Review them one by one."
        )
        let many = Array(repeating: RecoveredCopyContent.unreadable, count: 12_345)
        #expect(text.cardText(for: many) == "12,345 earlier copies of your data. Review them one by one.")
    }

    // MARK: - Dates

    @Test func spokenDateRange_saysTo_withFullMonths() {
        let range = text.dates(Self.first...Self.last)
        #expect(range.shown == "3 Mar 2024 – 9 Nov 2026")
        #expect(range.spoken == "3 March 2024 to 9 November 2026")
    }

    @Test func dateRange_ofOneDay_isOneDate() {
        let day = text.dates(Self.first...Self.first.addingTimeInterval(3600))
        #expect(day == RecoveredLine(shown: "3 Mar 2024", spoken: "3 March 2024"))
    }

    // MARK: - Restore

    @Test func restoreLabel_followsTheOffer() {
        #expect(text.restoreLabel(.drinks(1)) == "Restore 1 Drink")
        #expect(text.restoreLabel(.drinks(2)) == "Restore 2 Drinks")
        #expect(text.restoreLabel(.drinks(12_345)) == "Restore 12,345 Drinks")
        #expect(text.restoreLabel(.profile) == "Restore Profile")
        #expect(text.restoreLabel(.templates) == "Restore Templates")
        #expect(text.restoreLabel(.nothing) == nil)
    }

    @Test func comparisonFooter_followsTheOffer_andNamesTheProfile() {
        let added = """
            Only new drinks are added. Drinks already in the app stay as they are. \
            A drink you deleted earlier counts as new.
            """
        #expect(text.comparisonFooter(Self.preview(.drinks(2))) == added)
        #expect(
            text.comparisonFooter(Self.preview(.drinks(2), note: .restoredToo)) == added + " The profile is restored too."
        )
        #expect(
            text.comparisonFooter(Self.preview(.drinks(2), note: .currentStays))
                == added + " Your current profile stays as it is."
        )
        #expect(
            text.comparisonFooter(Self.preview(.profile, note: .restoredToo))
                == "There are no new drinks in this copy. The profile is restored."
        )
        #expect(
            text.comparisonFooter(Self.preview(.templates))
                == "There are no new drinks in this copy. The templates are added."
        )
        #expect(
            text.comparisonFooter(Self.preview(.nothing, note: .currentStays))
                == "There is nothing new to restore from this copy."
        )
    }

    @Test func summaryFooter_leavesOutTheDeletion_whenTheDateWasNotWritten() {
        let skipped = "Skipped drinks were already in the app."
        let stays = " This copy stays in Settings and is deleted after 21 January 2027."
        let rejected = " Drinks that can't be restored have a value that isn't valid, such as the date, amount or strength."
        #expect(text.summaryFooter(Self.result(2, skipped: 1), deletedAfter: Self.deletion) == skipped + stays)
        #expect(
            text.summaryFooter(Self.result(2, skipped: 1, rejected: 1), deletedAfter: Self.deletion)
                == skipped + stays + rejected
        )
        #expect(text.summaryFooter(Self.result(2, skipped: 1), deletedAfter: nil) == skipped)
    }

    @Test func summaryFooter_saysWhyTemplatesCannotBeRestored() {
        let skipped = "Skipped drinks were already in the app."
        let drinks = " Drinks that can't be restored have a value that isn't valid, such as the date, amount or strength."
        let templates = " Templates that can't be restored have a type, volume or strength that isn't valid."
        #expect(text.summaryFooter(Self.result(2, skipped: 1, templates: 1), deletedAfter: nil) == skipped + templates)
        #expect(
            text.summaryFooter(Self.result(2, skipped: 1, rejected: 1, templates: 1), deletedAfter: nil)
                == skipped + drinks + templates
        )
    }

    @Test func deletedAfterFooter_usesTheFullMonth() {
        #expect(text.deletedAfterFooter(Self.deletion) == "This copy is deleted after 21 January 2027.")
    }

    @Test func dismissMessage_namesTheDate_afterWhichTheCopyIsDeleted() {
        #expect(
            text.dismissMessage(deletedAfter: Self.deletion)
                == "Nothing is restored. The copy stays in Settings and is deleted after 21 January 2027."
        )
    }

    @Test func deleteMessage_namesTheDrinks_onlyWhenTheyAreKnown() {
        let end = " will be permanently deleted. Drinks in the app stay. This cannot be undone."
        #expect(text.deleteMessage(drinks: 142) == "This copy with 142 drinks" + end)
        #expect(text.deleteMessage(drinks: 1) == "This copy with 1 drink" + end)
        #expect(text.deleteMessage(drinks: 0) == "This copy" + end)
        #expect(text.deleteMessage(drinks: nil) == "This copy" + end)
    }

    @Test func restoreAnnouncement_givesTheRealNumbers() {
        #expect(text.restoreAnnouncement(Self.result(37, skipped: 105)) == "Restore complete. 37 drinks added, 105 skipped.")
        #expect(text.restoreAnnouncement(Self.result(1, skipped: 0)) == "Restore complete. 1 drink added, 0 skipped.")
        #expect(
            text.restoreAnnouncement(Self.result(0, skipped: 12_345, rejected: 2))
                == "Restore complete. 0 drinks added, 12,345 skipped, 2 can't be restored."
        )
    }

    /// A template that cannot be restored is no drink, so it does not change the count of the drinks.
    @Test func restoreAnnouncement_namesTemplatesOnTheirOwn() {
        #expect(
            text.restoreAnnouncement(Self.result(1, skipped: 0, templates: 2))
                == "Restore complete. 1 drink added, 0 skipped. Templates That Can't Be Restored: 2."
        )
        #expect(
            text.restoreAnnouncement(Self.result(1, skipped: 0, rejected: 3, templates: 12_345))
                == "Restore complete. 1 drink added, 0 skipped, 3 can't be restored. Templates That Can't Be Restored: 12,345."
        )
    }

    // MARK: - Words

    /// The screen also shows a JSON backup in Phase 15.1, so no text names the place it came from.
    @Test func noText_namesAStore_aSnapshot_orADatabase() throws {
        let url = try #require(Bundle.main.url(forResource: "Localizable", withExtension: "strings", subdirectory: nil, localization: "en"))
        let table = try #require(NSDictionary(contentsOf: url) as? [String: String])
        let recovered = table.filter { $0.key.hasPrefix("recovered.") }
        #expect(recovered.count > 20)
        for (key, value) in recovered {
            #expect(value.firstMatch(of: /(?i)\b(stores?|snapshots?|database|sqlite|corrupt|damaged)\b/) == nil, "\(key)")
        }
    }
}
