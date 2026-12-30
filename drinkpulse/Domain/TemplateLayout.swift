import Foundation

/// Where the user's templates stand in the Add Drink list. The raw values are stored in
/// `UserProfile.templateLayoutRaw`, so they must not be renamed.
nonisolated enum TemplateLayout: String, CaseIterable, Sendable {
    case ownSection, byCategory
}
