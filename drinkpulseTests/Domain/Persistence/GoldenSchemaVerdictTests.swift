import Testing
import Foundation

/// FOUND-03 negative cases (Phase 12 D-03, D-04, D-05): every verdict and its wording is proven on
/// injected rows, so no real schema is ever amended to show that the guard fires.
struct GoldenSchemaVerdictTests {

    private static let structural = """
        entity Sample unique=[] index=[]
          A amount type=Double opt=false orig= hm=- unique=false transf=false codable=false opts=0
          A note type=Optional<String> opt=true orig= hm=- unique=false transf=false codable=false opts=0
        """
    private static let flippedOptional = structural.replacingOccurrences(
        of: "A amount type=Double opt=false", with: "A amount type=Double opt=true"
    )
    private static let hashA = String(repeating: "a", count: 64)
    private static let hashB = String(repeating: "b", count: 64)
    private static let hashC = String(repeating: "c", count: 64)

    private static func golden(hashesVersion: Int = 3) -> GoldenSchemaRow {
        GoldenSchemaRow(
            name: "SchemaV1", identifier: "1.0.0", structural: structural,
            entityHashes: ["Other": hashA, "Sample": hashB], digest: "digest-golden",
            hashesVersion: hashesVersion, frameworkVersion: 1634
        )
    }

    private static func fresh(
        structural: String = structural,
        entityHashes: [String: String] = ["Other": hashA, "Sample": hashB],
        digest: String = "digest-golden",
        hashesVersion: Int = 3
    ) -> FreshSchemaFingerprint {
        FreshSchemaFingerprint(
            name: "SchemaV1", identifier: "1.0.0", structural: structural,
            entityHashes: entityHashes, digest: digest,
            hashesVersion: hashesVersion, frameworkVersion: 1700
        )
    }

    private static func message(_ fresh: FreshSchemaFingerprint, golden: GoldenSchemaRow?, isLatest: Bool = false) -> String {
        let verdict = GoldenSchemaCheck.evaluate(golden: golden, fresh: fresh)
        return GoldenSchemaCheck.message(for: verdict, golden: golden, fresh: fresh, isLatest: isLatest)
    }

    @Test func identicalRowAndFingerprint_match() {
        #expect(GoldenSchemaCheck.evaluate(golden: Self.golden(), fresh: Self.fresh()) == .match)
    }

    @Test func missingRow_failsWithNoGoldenEntry_andPrintsPasteableEntry() {
        let fresh = Self.fresh()
        #expect(GoldenSchemaCheck.evaluate(golden: nil, fresh: fresh) == .missingRow)

        let message = Self.message(fresh, golden: nil)
        #expect(message.hasPrefix("no golden entry for SchemaV1"))
        let entry = fresh.pasteableEntry()
        #expect(entry.trimmingCharacters(in: .whitespaces).hasPrefix("GoldenSchemaRow("))
        #expect(message.contains(entry))
        #expect(entry.contains("\"Sample\": \"\(Self.hashB)\""))
        #expect(entry.contains("A note type=Optional<String> opt=true"))
    }

    @Test func structuralLineChanged_isAmended_showsChangedLines_andNeverSaysRegenerate() {
        let fresh = Self.fresh(structural: Self.flippedOptional)
        let expectedLines = [
            "- " + "Sample: A amount type=Double opt=false orig= hm=- unique=false transf=false codable=false opts=0",
            "+ " + "Sample: A amount type=Double opt=true orig= hm=- unique=false transf=false codable=false opts=0",
        ]
        #expect(GoldenSchemaCheck.evaluate(golden: Self.golden(), fresh: fresh) == .amended(changedLines: expectedLines))

        let message = Self.message(fresh, golden: Self.golden())
        #expect(message.hasPrefix("SchemaV1 structural fingerprint changed"))
        #expect(message.contains("you AMENDED a shipped schema"))
        #expect(message.contains("Revert; add SchemaV(N+1) + stage."))
        #expect(expectedLines.allSatisfy { message.contains($0) })
        #expect(!message.lowercased().contains("regenerate"))
    }

    @Test func removedLineThatAnotherEntityAlsoHas_stillShowsInChangedLines() {
        let twoEntities = """
            entity Other unique=[] index=[]
              A uuid type=UUID opt=false orig= hm=- unique=false transf=false codable=false opts=0
            entity Sample unique=[] index=[]
              A uuid type=UUID opt=false orig= hm=- unique=false transf=false codable=false opts=0
            """
        let goldenRow = GoldenSchemaRow(
            name: "SchemaV1", identifier: "1.0.0", structural: twoEntities,
            entityHashes: ["Other": Self.hashA, "Sample": Self.hashB], digest: "digest-golden",
            hashesVersion: 3, frameworkVersion: 1634
        )
        let withoutSampleUUID = twoEntities.replacingOccurrences(
            of: "entity Sample unique=[] index=[]\n  A uuid type=UUID opt=false orig= hm=- unique=false transf=false codable=false opts=0",
            with: "entity Sample unique=[] index=[]"
        )
        let fresh = Self.fresh(structural: withoutSampleUUID)
        #expect(GoldenSchemaCheck.evaluate(golden: goldenRow, fresh: fresh) == .amended(changedLines: [
            "- " + "Sample: A uuid type=UUID opt=false orig= hm=- unique=false transf=false codable=false opts=0",
        ]))
    }

    @Test func structuralAndStoreHashesChanged_isAmended_notStoreHashChanged() {
        let fresh = Self.fresh(
            structural: Self.flippedOptional,
            entityHashes: ["Other": Self.hashA, "Sample": Self.hashC],
            digest: "digest-fresh"
        )
        let verdict = GoldenSchemaCheck.evaluate(golden: Self.golden(), fresh: fresh)
        #expect(verdict != .storeHashChanged)
        #expect(verdict == .amended(changedLines: [
            "- " + "Sample: A amount type=Double opt=false orig= hm=- unique=false transf=false codable=false opts=0",
            "+ " + "Sample: A amount type=Double opt=true orig= hm=- unique=false transf=false codable=false opts=0",
        ]))
        #expect(!Self.message(fresh, golden: Self.golden()).lowercased().contains("regenerate"))
    }

    @Test func onlyEntityHashChanged_isStoreHashChanged_withOSChangeMessage() {
        let fresh = Self.fresh(entityHashes: ["Other": Self.hashA, "Sample": Self.hashC])
        #expect(GoldenSchemaCheck.evaluate(golden: Self.golden(), fresh: fresh) == .storeHashChanged)

        let message = Self.message(fresh, golden: Self.golden())
        #expect(message.hasPrefix("SchemaV1 store hash changed, structure unchanged"))
        #expect(message.contains("OS/SwiftData hash change"))
        #expect(message.contains("Verify migration tests, then regenerate golden table"))
        #expect(message.contains("hashesVersion golden=3 now=3, frameworkVersion golden=1634 now=1700"))
        #expect(message.contains("drinkpulse/Domain/"))
        #expect(message.contains(fresh.pasteableEntry()))
        #expect(!message.contains("AMENDED"))
    }

    @Test func onlyDigestChanged_isStoreHashChanged() {
        let fresh = Self.fresh(digest: "digest-fresh")
        #expect(GoldenSchemaCheck.evaluate(golden: Self.golden(), fresh: fresh) == .storeHashChanged)
    }

    @Test func hashesVersionChanged_saysHashAlgorithmVersionChanged() {
        let fresh = Self.fresh(digest: "digest-fresh", hashesVersion: 4)
        let message = Self.message(fresh, golden: Self.golden())
        #expect(message.contains("hash algorithm version changed: OS/SwiftData update, expected"))
        #expect(message.contains("hashesVersion golden=3 now=4"))
    }

    @Test func sameHashesVersion_doesNotClaimAlgorithmChange() {
        let fresh = Self.fresh(digest: "digest-fresh")
        #expect(!Self.message(fresh, golden: Self.golden()).contains("hash algorithm version changed"))
    }

    @Test func amendedLatestSchema_saysFreezeAsNestedSnapshot() {
        let fresh = Self.fresh(structural: Self.flippedOptional)
        let message = Self.message(fresh, golden: Self.golden(), isLatest: true)
        #expect(message.contains("freeze it as a nested snapshot"))
        #expect(message.contains("MigrationStage"))
        #expect(!message.lowercased().contains("regenerate"))
    }

    @Test func amendedOlderSchema_doesNotSayFreeze() {
        let fresh = Self.fresh(structural: Self.flippedOptional)
        #expect(!Self.message(fresh, golden: Self.golden(), isLatest: false).contains("freeze it as a nested snapshot"))
    }
}
