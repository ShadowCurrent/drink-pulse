/// What the screens of a copy can ask for. The wiring is in `RecoveredDataView`; previews and a
/// later JSON backup use their own closures.
struct RecoveredCopyActions {
    var restore: () -> Void = {}
    /// Add to Apple Health and Try Again.
    var addToHealth: () -> Void = {}
    var declineHealth: () -> Void = {}
    var export: () -> Void = {}
    var saveFiles: () -> Void = {}
    var retry: () -> Void = {}
    var dismiss: () -> Void = {}
    var delete: () -> Void = {}
}
