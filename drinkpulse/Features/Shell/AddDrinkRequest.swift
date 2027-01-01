/// The rule for a request from outside the app: the widget's link or a tap on the reminder.
nonisolated enum AddDrinkRequest {
    /// Whether Add Drink opens now. Under a cover the request waits. An open form stays as the user left
    /// it, and the request is used up, so that nothing opens later (owner decision, 2027-01-01).
    static func opensNow(isPending: inout Bool, isCovered: Bool, isFormOpen: Bool) -> Bool {
        guard isPending, !isCovered else { return false }
        isPending = false
        return !isFormOpen
    }
}
