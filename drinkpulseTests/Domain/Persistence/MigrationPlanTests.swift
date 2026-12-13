import Testing
import Foundation
import SwiftData
@testable import drinkpulse

/// Pure checks over a migration plan's shape, so the identifier rule can be proven on
/// injected lists without editing MigrationPlan.
enum MigrationPlanShape {

    /// One line per adjacent pair that is not strictly increasing, compared by
    /// (major, minor, patch). Equal neighbours are reported, never merged.
    static func identifierViolations(_ ids: [Schema.Version]) -> [String] {
        var violations: [String] = []
        for index in ids.indices.dropFirst() {
            let previous = key(ids[index - 1])
            let current = key(ids[index])
            if current == previous {
                violations.append("duplicate at index \(index)")
            } else if current < previous {
                violations.append("not increasing at index \(index)")
            }
        }
        return violations
    }

    /// The from/to schema types of a stage, compared by ObjectIdentifier. A future
    /// MigrationStage case records an Issue and returns nil.
    static func stageEndpoints(_ stage: MigrationStage) -> (from: ObjectIdentifier, to: ObjectIdentifier)? {
        switch stage {
        case let .lightweight(fromVersion, toVersion):
            return (ObjectIdentifier(fromVersion), ObjectIdentifier(toVersion))
        case let .custom(fromVersion, toVersion, _, _):
            return (ObjectIdentifier(fromVersion), ObjectIdentifier(toVersion))
        @unknown default:
            Issue.record("Unknown MigrationStage case: \(stage)")
            return nil
        }
    }

    private static func key(_ version: Schema.Version) -> (Int, Int, Int) {
        (version.major, version.minor, version.patch)
    }
}

/// FOUND-04: MigrationPlan identifiers are unique and strictly increasing, the stage
/// chain follows the schema order, and the last schema is the live model set.
@MainActor
struct MigrationPlanTests {

    @Test func identifiers_strictlyIncreasing_reportNothing() {
        let ids = [Schema.Version(1, 0, 0), Schema.Version(2, 0, 0), Schema.Version(3, 0, 0)]
        #expect(MigrationPlanShape.identifierViolations(ids).isEmpty)
    }

    @Test func identifiers_withEqualNeighbours_reportDuplicate() {
        let ids = [Schema.Version(1, 0, 0), Schema.Version(2, 0, 0), Schema.Version(2, 0, 0)]
        #expect(MigrationPlanShape.identifierViolations(ids) == ["duplicate at index 2"])
    }

    @Test func identifiers_withDecrease_reportNotIncreasing() {
        let ids = [Schema.Version(1, 0, 0), Schema.Version(3, 0, 0), Schema.Version(2, 0, 0)]
        #expect(MigrationPlanShape.identifierViolations(ids) == ["not increasing at index 2"])
    }

    @Test func migrationPlanIdentifiers_areUniqueAndStrictlyIncreasing() {
        let ids = MigrationPlan.schemas.map { $0.versionIdentifier }
        let violations = MigrationPlanShape.identifierViolations(ids)
        #expect(violations.isEmpty, "MigrationPlan.schemas identifiers \(ids): \(violations)")
    }

    @Test func stages_chainTheSchemasInOrder() throws {
        let schemas = MigrationPlan.schemas
        let stages = MigrationPlan.stages
        try #require(stages.count == schemas.count - 1)
        for (index, stage) in stages.enumerated() {
            let endpoints = try #require(MigrationPlanShape.stageEndpoints(stage))
            #expect(endpoints.from == ObjectIdentifier(schemas[index]), "stage \(index) fromVersion")
            #expect(endpoints.to == ObjectIdentifier(schemas[index + 1]), "stage \(index) toVersion")
        }
    }

    @Test func lastSchema_modelsAreTheLiveTypes() throws {
        let last = try #require(MigrationPlan.schemas.last)
        let models = Set(last.models.map { ObjectIdentifier($0) })
        let live: Set<ObjectIdentifier> = [
            ObjectIdentifier(DrinkTemplate.self),
            ObjectIdentifier(ConsumptionEvent.self),
            ObjectIdentifier(UserProfile.self),
        ]
        #expect(models == live)
        #expect(last.models.count == 3)
    }

    @Test func lastStageIsCustom_followsTheLastStageKind() {
        #expect(!MigrationPlan.lastStageIsCustom) // v4ToV5 is lightweight
        #expect(MigrationPlan.isCustom(ThrowingDidMigratePlan.stages.last))
        #expect(!MigrationPlan.isCustom(nil))
    }
}
