import Foundation

/// One shipped schema version as recorded in `GoldenSchemaTable` (Phase 12 D-02, D-05).
///
/// `identifier` is informational (production stores always carry `1.0.0`, so only the hashes
/// identify a version). `hashesVersion` and `frameworkVersion` are stored only to word the
/// store-hash-changed message, never asserted on their own (RESEARCH Open Question 2).
nonisolated struct GoldenSchemaRow: Equatable, Sendable {
    /// Type name of the versioned schema, for example `SchemaV1`.
    let name: String
    /// `versionIdentifier` as `major.minor.patch`.
    let identifier: String
    /// `SchemaFingerprint.structural(of:)` text.
    let structural: String
    /// `NSStoreModelVersionHashes`: entity name to lowercase hex of the 32-byte hash.
    let entityHashes: [String: String]
    /// `NSStoreModelVersionHashesDigest`.
    let digest: String
    /// `NSStoreModelVersionHashesVersion`.
    let hashesVersion: Int
    /// `NSPersistenceFrameworkVersion`.
    let frameworkVersion: Int
}

/// The fingerprints of one schema version computed in this test run.
nonisolated struct FreshSchemaFingerprint: Equatable, Sendable {
    let name: String
    let identifier: String
    let structural: String
    let entityHashes: [String: String]
    let digest: String
    let hashesVersion: Int
    let frameworkVersion: Int

    /// A `GoldenSchemaRow(...)` literal ready to paste into the golden table (D-05).
    func pasteableEntry() -> String {
        let structuralBody = structural
            .split(separator: "\n", omittingEmptySubsequences: false)
            .map { "        \($0)" }
            .joined(separator: "\n")
        let hashes = entityHashes.keys.sorted()
            .map { "            \"\($0)\": \"\(entityHashes[$0] ?? "")\"," }
            .joined(separator: "\n")
        return """
            GoldenSchemaRow(
                name: "\(name)",
                identifier: "\(identifier)",
                structural: #\"\"\"
        \(structuralBody)
                \"\"\"#,
                entityHashes: [
        \(hashes)
                ],
                digest: "\(digest)",
                hashesVersion: \(hashesVersion),
                frameworkVersion: \(frameworkVersion)
            ),
        """
    }
}

/// The outcome of comparing a fresh fingerprint with its golden row (D-03).
nonisolated enum GoldenVerdict: Equatable, Sendable {
    case match
    case missingRow
    /// The structural text differs; lines prefixed `- ` are golden, `+ ` are fresh.
    case amended(changedLines: [String])
    case storeHashChanged
}

/// Pure verdict and message logic, tested on injected rows by `GoldenSchemaVerdictTests`.
nonisolated enum GoldenSchemaCheck {

    /// No row: `missingRow`. Structural text differs: `amended` (takes precedence over any store
    /// difference). Only the entity hashes or the digest differ: `storeHashChanged`. Else `match`.
    static func evaluate(golden: GoldenSchemaRow?, fresh: FreshSchemaFingerprint) -> GoldenVerdict {
        guard let golden else { return .missingRow }
        if golden.structural != fresh.structural {
            return .amended(changedLines: changedLines(golden: golden.structural, fresh: fresh.structural))
        }
        if golden.entityHashes != fresh.entityHashes || golden.digest != fresh.digest {
            return .storeHashChanged
        }
        return .match
    }

    /// The failure text for `verdict` in the owner-accepted shape (12-CONTEXT specifics).
    /// `isLatest` marks the last schema in `MigrationPlan.schemas`, which points at the live
    /// model classes (D-04).
    static func message(
        for verdict: GoldenVerdict,
        golden: GoldenSchemaRow?,
        fresh: FreshSchemaFingerprint,
        isLatest: Bool
    ) -> String {
        switch verdict {
        case .match:
            return "\(fresh.name) matches its golden row"
        case .missingRow:
            return "no golden entry for \(fresh.name); add this entry:\n" + fresh.pasteableEntry()
        case .amended(let changedLines):
            return amendedMessage(name: fresh.name, changedLines: changedLines, isLatest: isLatest)
        case .storeHashChanged:
            return storeHashChangedMessage(golden: golden, fresh: fresh)
        }
    }

    // MARK: - Messages

    private static func amendedMessage(name: String, changedLines: [String], isLatest: Bool) -> String {
        var lines = [
            "\(name) structural fingerprint changed",
            "  -> you AMENDED a shipped schema.",
            "     Revert; add SchemaV(N+1) + stage.",
            "Changed lines (- golden, + now):",
        ]
        lines += changedLines.map { "    \($0)" }
        if isLatest {
            lines.append(
                "\(name) points at the live model classes: freeze it as a nested snapshot "
                    + "and add the next SchemaV plus a MigrationStage."
            )
        }
        return lines.joined(separator: "\n")
    }

    private static func storeHashChangedMessage(golden: GoldenSchemaRow?, fresh: FreshSchemaFingerprint) -> String {
        let goldenHashesVersion = golden.map { String($0.hashesVersion) } ?? "-"
        let goldenFrameworkVersion = golden.map { String($0.frameworkVersion) } ?? "-"
        var lines = [
            "\(fresh.name) store hash changed, structure unchanged",
            "  -> OS/SwiftData hash change.",
            "     Verify migration tests, then regenerate golden table.",
            "hashesVersion golden=\(goldenHashesVersion) now=\(fresh.hashesVersion), "
                + "frameworkVersion golden=\(goldenFrameworkVersion) now=\(fresh.frameworkVersion)",
        ]
        if let golden, golden.hashesVersion != fresh.hashesVersion {
            lines.append("hash algorithm version changed: OS/SwiftData update, expected")
        }
        lines.append(
            "If git diff shows any change under drinkpulse/Domain/, treat this as an amendment, "
                + "not an OS change."
        )
        lines.append("Fresh entry:")
        lines.append(fresh.pasteableEntry())
        return lines.joined(separator: "\n")
    }

    /// Symmetric line difference: golden-only lines as `- `, then fresh-only lines as `+ `.
    /// Property lines carry no entity name and identical lines occur in several entities (`uuid`,
    /// `icon`, `abv`), so each is qualified with its entity first. Without that, removing a
    /// property that another entity also has would give an empty diff.
    private static func changedLines(golden: String, fresh: String) -> [String] {
        let goldenLines = entityQualifiedLines(golden)
        let freshLines = entityQualifiedLines(fresh)
        let goldenSet = Set(goldenLines)
        let freshSet = Set(freshLines)
        return goldenLines.filter { !freshSet.contains($0) }.map { "- \($0)" }
            + freshLines.filter { !goldenSet.contains($0) }.map { "+ \($0)" }
    }

    /// Entity lines unchanged; every property line becomes `Entity: <line without indent>`.
    private static func entityQualifiedLines(_ structural: String) -> [String] {
        var entity = ""
        return structural.components(separatedBy: "\n").map { line in
            if line.hasPrefix("entity ") {
                entity = line.split(separator: " ").dropFirst().first.map(String.init) ?? ""
                return line
            }
            return entity.isEmpty ? line : "\(entity): \(line.trimmingCharacters(in: .whitespaces))"
        }
    }
}
