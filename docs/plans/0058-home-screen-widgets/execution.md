# 0058 — Execution Log

Append-only. Never edit or delete previous entries.

---

## 2027-01-01 — Start: plan frozen, rulings before the first task

### Done
- The owner approved the plan. Branch `plan-0058-home-screen-widgets` from `widgets-prototype` (`eb3d70d0`).
- Agents as in the plan: Opus, effort high, one implementer at a time in the main checkout, a fresh reviewer after each task.

### Rulings of the main session, from checking the plan against the code
1. **Membership of the widget target.** Task 3 adds `WidgetSummary.swift` and `WidgetSummaryFile.swift` to the exception set; Tasks 5 and 6 add their own new shared
   files there, although their file lists do not name `project.pbxproj`.
2. **Amounts that are not finite.** `JSONEncoder` throws for infinity and NaN, and one such number would block every later write. The builder gives only finite values:
   a fraction or height that is not finite becomes 0, as `alcoholGrams(density:)` does.
3. **Checks by hand in the simulator** that log or delete data run on a new iPhone 18 Pro simulator that is deleted afterwards, so the owner's simulator keeps its data.
4. **Existing code of the prototype** (`RootShellView.onOpenURL`, the Add Drink link) stays until Task 6 replaces it.

## 2027-01-01 — Task 1: the store stays in the app container

### Done
- `StoreBootstrap.productionConfiguration` passes `groupContainer: .none`. Commit `a305e601`; reviewed for data safety, approved without findings that need a change.

### Proof that the tests can fail (throwaway worktree, new simulator, both deleted)
- App Group entitlement and no `.none`: both tests fail. The app really created `default.store` with its WAL under `Shared/AppGroup/.../Library/Application Support`, and none
  in its own Application Support.
- Same entitlement with `.none`: both pass, and the store is in the app's Application Support, although a store still existed in the group.
- It is the only on-disk configuration without an explicit URL. In-memory and explicit-URL configurations do not change under the entitlement.

### Sources
- SwiftData `ModelConfiguration.init(_:schema:isStoredInMemoryOnly:allowsSave:groupContainer:cloudKitDatabase:)` (Xcode documentation), `GroupContainer.automatic` and `.none`
  (developer.apple.com), iOS 17.0+: `.automatic` is the default and uses "the app's primary group container as the root location for the persistent storage".

### Verification
- `StoreBootstrapTests`, `RecoveredCopyCatalogTests`, `StoreOpenCoordinatorTests`, `StoreOpenCoordinatorEndToEndTests`: 95 of 95 passed, no warnings.
- Without the entitlement the two tests pass either way; they guard from Task 3 on. Proven on the iOS 27.3 simulator, not on a device (owner hand-check 1).
