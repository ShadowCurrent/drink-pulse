import CryptoKit
import Foundation

/// Identity for rows whose source stores no uuid: a store of the first schema (its migration
/// gives every row a new random uuid at each open) and old JSON records. The uuid is derived
/// from the content, so the same row gets the same uuid at every read and a second restore can
/// recognise what the first one added (ADR-0018).
///
/// The formula is frozen by a golden test, because restored rows keep the result in the store.
/// It is the first 16 bytes of the SHA-256 of these parts, in this order:
/// - the ASCII tag of the row type;
/// - drink: date (seconds since the reference date), volume, strength, quantity, category, ordinal;
/// - template: name, category, volume, strength, ordinal.
///
/// Numbers are 8 big-endian bytes (a `Double` by its bit pattern); a text is its UTF-8 length as
/// such a number, then its bytes. The ordinal counts the rows with equal parts from 0, so two
/// identical drinks stay two drinks. `Hasher` cannot be used: it is seeded per process.
///
/// Apple source (Xcode DocumentationSearch, 2026-12-22): CryptoKit `SHA256.hash(data:)`.
nonisolated extension RecoveredRecords {

    static func content(of drink: ExportRecord) -> Data {
        var data = Data("drinkpulse.recovered.drink".utf8)
        data.append(number: drink.consumptionDate.timeIntervalSinceReferenceDate.bitPattern)
        data.append(number: drink.volumeMl.bitPattern)
        data.append(number: drink.abv.bitPattern)
        data.append(number: Int64(drink.quantity))
        data.append(text: drink.category)
        return data
    }

    static func content(of template: TemplateRecord) -> Data {
        var data = Data("drinkpulse.recovered.template".utf8)
        data.append(text: template.name)
        data.append(text: template.category)
        data.append(number: template.defaultVolumeMl.bitPattern)
        data.append(number: template.abv.bitPattern)
        return data
    }

    /// Fills every missing uuid, or replaces all of them when the stored ones mean nothing.
    /// Returns the records in their order and the derived uuids.
    static func identified<Record>(
        _ records: [Record], uuid: WritableKeyPath<Record, UUID?>, replacingAll: Bool, content: (Record) -> Data
    ) -> (records: [Record], assigned: Set<UUID>) {
        var records = records
        var assigned: Set<UUID> = []
        var ordinals: [Data: Int64] = [:]
        for index in records.indices where replacingAll || records[index][keyPath: uuid] == nil {
            var data = content(records[index])
            let ordinal = ordinals[data, default: 0]
            ordinals[data] = ordinal + 1
            data.append(number: ordinal)
            let derived = derivedUUID(of: data)
            records[index][keyPath: uuid] = derived
            assigned.insert(derived)
        }
        return (records, assigned)
    }

    /// Takes the uuid from rows that share it and their clock but not their content. A migration from
    /// the first schema that ended before its save leaves such rows: all of them carry the default
    /// uuid and the default clock, so neither tells them apart (ADR-0019). Two versions of one
    /// record have different clocks and are not touched, and neither is a row without a clock.
    static func withoutSharedUUIDs<Record>(
        _ records: [Record], uuid: WritableKeyPath<Record, UUID?>, modifiedDate: (Record) -> Date?,
        content: (Record) -> Data
    ) -> [Record] {
        func key(_ record: Record) -> SharedKey? {
            guard let id = record[keyPath: uuid], let clock = modifiedDate(record) else { return nil }
            return SharedKey(uuid: id, clock: clock)
        }
        var contents: [SharedKey: Set<Data>] = [:]
        for record in records {
            if let key = key(record) { contents[key, default: []].insert(content(record)) }
        }
        return records.map { record in
            guard let key = key(record), contents[key, default: []].count > 1 else { return record }
            var record = record
            record[keyPath: uuid] = nil
            return record
        }
    }

    private static func derivedUUID(of data: Data) -> UUID {
        var bytes: uuid_t = (0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0)
        withUnsafeMutableBytes(of: &bytes) { $0.copyBytes(from: Array(SHA256.hash(data: data).prefix(16))) }
        return UUID(uuid: bytes)
    }
}

private nonisolated struct SharedKey: Hashable {
    let uuid: UUID
    let clock: Date
}

private nonisolated extension Data {
    mutating func append(number: some FixedWidthInteger) {
        Swift.withUnsafeBytes(of: number.bigEndian) { append(contentsOf: $0) }
    }

    mutating func append(text: String) {
        append(number: Int64(text.utf8.count))
        append(contentsOf: text.utf8)
    }
}
