import SwiftUI

/// Bindings for Settings controls that keep the LWW contract: a write that does not change
/// the value leaves `modifiedDate` alone (a menu re-selecting the current value is a no-op).
@MainActor
extension UserProfile {
    /// A control reads its binding again before Settings has noticed that Delete All Data removed the
    /// profile. The binding then keeps its last value and writes nothing.
    func touchingBinding<T: Equatable>(_ keyPath: ReferenceWritableKeyPath<UserProfile, T>) -> Binding<T> {
        let last = self[keyPath: keyPath]
        return Binding(
            get: { self.isRemoved ? last : self[keyPath: keyPath] },
            set: { newValue in
                guard !self.isRemoved, self[keyPath: keyPath] != newValue else { return }
                self[keyPath: keyPath] = newValue
                self.touch()
            }
        )
    }
}
