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
