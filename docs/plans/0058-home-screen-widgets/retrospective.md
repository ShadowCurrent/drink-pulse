# 0058 — Retrospective

**Completed**: 2027-01-01

## What went well
- The danger of this plan was the store, not the widget. Task 1 pinned its place first, and a throwaway copy proved that the tests fail when `groupContainer: .none` is missing: the store then really lands in the App Group.
- The widget takes its numbers from `DashboardViewModel`, so they equal the Today screen. Checked on the Home Screen in all sizes, also over the limit.
- Running all unit tests before closing found a regression that every scoped run and three reviews had missed.
- The fixer did not take a proposed one-line fix as given. It would have crashed the app when a save runs off the main thread.

## What went wrong / surprises
- A Combine subscription to `ModelContext.didSave` that receives the notification keeps its context, and so the store, alive. Pass on only the signal.
- The first version of the summary took about 185 ms, above the limit of the plan. The owner chose to let `DashboardViewModel` reuse its daily sums; now about 40 ms.
- The controller's first ruling for Add Drink with an open form was to wait. The owner wanted the tap ignored. A question about what the user sees belongs to the owner.
- The link could close a changed form without a question. The reminder had the same fault before this plan.
- "The build was cancelled by a user interaction in Xcode" came without any user. It followed a parallel build and test, or an edit of `project.pbxproj`. One Xcode call at a time, and a pause after such an edit, avoided it.

## Decisions made during execution
- Add Drink from the widget or the reminder is ignored while a form is open (owner).
- Each activation of the app reloads the widget once, also without a change. This deviates from `design.md`.
- All rulings are in `execution.md`.

## Leftover open questions
- On the owner's iPhone: the store after the update, a locked screen, StandBy, and the widget after unlocking. The simulator does not lock files.
- Delete Data that ends in the background with Apple Health on: unit tests only.
- VoiceOver was not tried on the widget itself.
- `StoreDiskUsageTests` is unstable, and was before this plan. SQLite logs "vnode renamed while in use"; the recovery code deserves its own look.
- `explicitFolders` in `project.pbxproj` keeps the UI tests in `Features/Templates` from running.
- `CurrentDateRefresh` can receive a notification off the main thread; SwiftUI then logs a fault.
