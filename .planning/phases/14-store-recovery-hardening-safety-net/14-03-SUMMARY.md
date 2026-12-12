---
phase: 14-store-recovery-hardening-safety-net
plan: 03
subsystem: app-shell
tags: [swiftui, observation, store-recovery, blocking-screen, retry-policy, diagnostics, openurl, fileexporter]

requires:
  - phase: 14-store-recovery-hardening-safety-net
    provides: StartupError variant/allowsManualRetry/autoRetryTrigger, ProtectedDataProviding (14-01); StoreFileCopyItem/StoreCopyExport (14-02)
provides:
  - AppInfo + StartupDiagnosticsText.render (D-13 privacy-safe diagnostics)
  - SupportLinks (placeholder support email, digits-only App Store ID, updateURL, mailto via URLComponents)
  - StartupErrorScreenModel + StartupErrorAction/Event/ScreenState (all screen decisions)
  - ContainerLoader (@Observable @MainActor, single-flight open, D-06 retry policy, D-10 feedback, screen events)
  - PasteboardWriting / SystemPasteboard (owner-approved UIPasteboard behind a Services protocol)
  - Functional StartupErrorView (model + onEvent only) with previews per variant
  - Debug-only UI-test hooks -dp_uitest_force_store_failure <variant>, -dp_uitest_open_url, -dp_uitest_app_store_id
affects: [14-04, 14-05]

actuals:
  tokens: unknown
  tasks: 5
  commits: 4

tech-stack:
  added: []
  patterns:
    - "Blocking screen = value-type model built in the logic layer + thin view reporting StartupErrorEvent; a redesign touches only StartupErrorView.swift"
    - "ContainerLoader: initial load runs once; scene-phase reports de-duplicated, so re-fired .task/onChange(initial:) cannot re-open"
    - "UIKit API behind a Services protocol (second case after SystemProtectedData)"

key-files:
  created:
    - drinkpulse/Domain/Persistence/StartupDiagnostics+Text.swift
    - drinkpulse/Features/Shell/SupportLinks.swift
    - drinkpulse/Features/Shell/StartupErrorScreenModel.swift
    - drinkpulse/Features/Shell/ContainerLoader.swift
    - drinkpulse/Features/Shell/StartupErrorView+Previews.swift
    - drinkpulse/Services/PasteboardService.swift
    - drinkpulse/UITestSeed+StoreFailure.swift
    - drinkpulseTests/Domain/Persistence/StartupDiagnosticsTextTests.swift
    - drinkpulseTests/Features/Shell/StartupErrorScreenModelTests.swift
    - drinkpulseTests/Features/Shell/ContainerLoaderTests.swift
    - drinkpulseTests/Services/FakePasteboard.swift
    - drinkpulseUITests/Features/Shell/StartupErrorVariantsUITests.swift
  modified:
    - drinkpulse/Features/Shell/StartupErrorView.swift
    - drinkpulse/drinkpulseApp.swift
    - drinkpulse/Localizable.xcstrings
    - drinkpulse/UITestSeed.swift
    - drinkpulseUITests/Features/Shell/StartupErrorUITests.swift

key-decisions:
  - "Copy address uses UIPasteboard behind PasteboardWriting (owner decision a, 2026-12-12)"
  - "Support address: owner replied 'later'; placeholder support@example.invalid stays and plan 14-05 records the release blocker"
  - "ContainerLoader.loadIfNeeded is one-shot and scenePhaseDidChange ignores an unchanged phase, so SwiftUI re-running launch modifiers cannot re-open a locked store or auto-retry low space"
  - "Every attempt started from the blocking screen (manual or automatic) sets isRetrying, so Retry is disabled while any attempt runs"

patterns-established:
  - "Debug UI-test hooks for a screen live in UITestSeed+<Area>.swift with Release stubs (UITestSeed.swift stays under 300 lines)"

requirements-completed: [REC-15, REC-16, REC-03]

coverage:
  - id: D1
    description: "Diagnostics text holds only enum names and buckets; no path, file name, size, MB, date or error description; deterministic"
    requirement: REC-15
    verification:
      - kind: unit
        ref: "drinkpulseTests/Domain/Persistence/StartupDiagnosticsTextTests.swift (7 tests)"
        status: pass
    human_judgment: false
  - id: D2
    description: "D-09 action table per variant, App Store ID gate, migrationFailed without Retry, mail fallback, idempotent model, SupportLinks URLs"
    requirement: REC-15
    verification:
      - kind: unit
        ref: "drinkpulseTests/Features/Shell/StartupErrorScreenModelTests.swift (26 results)"
        status: pass
    human_judgment: false
  - id: D3
    description: "Single-flight open, manual retry with D-10 feedback, locked waiter, low-space foreground retry, retry ignored in flight, events"
    requirement: REC-03
    verification:
      - kind: unit
        ref: "drinkpulseTests/Features/Shell/ContainerLoaderTests.swift (21 tests)"
        status: pass
    human_judgment: false
  - id: D4
    description: "Each forced failure class shows its title and D-09 controls; Check for update gate; still-couldn't-open; mail fallback address"
    requirement: REC-15
    verification:
      - kind: ui
        ref: "drinkpulseUITests/Features/Shell/StartupErrorUITests.swift (6) + StartupErrorVariantsUITests.swift (5)"
        status: pass
    human_judgment: false
  - id: D5
    description: "Previews readable at AX5"
    verification:
      - kind: manual
        ref: "RenderPreview 'Corrupt file' at Dynamic Type AX 5, iPhone 18 Pro (owner delegated the check to the executor)"
        status: pass
    human_judgment: true
    rationale: "Functional readability judgment; owner asked the executor to check"
  - id: D6
    description: "Share and Save a copy system sheets, locked variant on a real locked device, fileExporter with three .data items"
    verification: []
    human_judgment: true
    rationale: "Locale-dependent system UI and device-only states; device checks in plan 14-05 (research A3)"

duration: 65min
completed: 2026-12-12
status: complete
---

# Phase 14 Plan 03: Functional blocking screen and retry policy Summary

**Typed store-open failures now reach a functional blocking screen per class with every D-09..D-14 action wired, and the D-06 retry policy runs in an @Observable ContainerLoader; the view is a pure renderer of a value-type model.**

## Performance

- **Duration:** ~65 min (10:15 -> 11:22, including two owner checkpoints)
- **Tasks:** 5 of 5 (Task 1 owner decision, Tasks 2-4 auto, Task 5 owner input), plus one final-review fix pass
- **Files:** 12 created, 5 modified

## Execution mode

Inline with `superpowers:executing-plans` + `superpowers:test-driven-development` (memory
gsd-plan-superpowers-execute). Ledger `.superpowers/sdd/14-03-PLAN/progress.md` (deleted at the end).
Red/green runs via Xcode MCP `RunSomeTests` on iPhone 18 Pro (iOS 27.2 simulator, active destination
confirmed with `XcodeListRunDestinations`); `task-done` ran each task's `<automated>` command (CLI).
Final whole-branch review by **one fresh superpowers reviewer subagent** (code-reviewer.md + review
package, range `b8c69f34..208f1c40`): 0 Critical, 2 Important (both fixed test-first), 6 Minor (deferred).

## Accomplishments

- `StartupDiagnosticsText.render` + `AppInfo`: fixed-order `key: value` lines, enum names and buckets only.
- `SupportLinks`: `support@example.invalid` placeholder, digits-only App Store ID, `mailURL` via `URLComponents`.
- `StartupErrorScreenModel`: D-09 table, D-06 Retry gate, App Store ID gate, D-12 mail fallback with Copy Address; equal inputs give equal models.
- `ContainerLoader`: single-flight open; locked keeps `.loading` and waits for the protected-data signal, Unlock variant only while active; low space re-opens on return to the foreground; migrationFailed has no manual Retry; manual Retry failure shows "Still couldn't open your data." and posts a VoiceOver announcement.
- `StartupErrorView`: `ContentUnavailableView` in a `ScrollView`, one standard button per model action, `ShareLink`, `fileExporter(items:)`, `openURL` with completion; no variant switch, no policy, no animation.
- App wiring through the loader; Debug hooks moved to `UITestSeed+StoreFailure.swift`; 19 new `startup.error.*` strings.

## Task Commits

1. **Task 1: Copy-address decision** — owner chose **a** (no commit)
2. **Task 2: diagnostics text, support links, screen model** - `0e307ebf` (feat)
3. **Task 3: ContainerLoader + PasteboardService** - `c97d5755` (feat)
4. **Task 4: view, wiring, strings, hooks, UI tests** - `208f1c40` (feat)
5. **Task 5: support address** — owner replied **later** (no commit)
6. **Final review fix** - `65a63d24` (fix)

## TDD evidence (red -> green)

- **Task 2 RED:** build failed — `Cannot find 'AppInfo' in scope`, `Cannot find 'StartupDiagnosticsText' in scope` (StartupDiagnosticsTextTests.swift). **GREEN:** 33/33 (MCP). `<automated>` (CLI): `** TEST SUCCEEDED **`.
- **Task 3 RED:** build failed — `FakePasteboard.swift:6 Cannot find type 'PasteboardWriting' in scope` (ContainerLoader absent). **GREEN:** 18/18 (MCP). `<automated>`: `** TEST SUCCEEDED **`.
- **Task 4** (not tdd): UI runs one class each — StartupErrorUITests 6/6, StartupErrorVariantsUITests 5/5. `<automated>`: both `** TEST SUCCEEDED **`.
- **Final fix RED:** `locked_backgroundThenLoadIfNeeded_doesNotReopen` and `lowSpace_samePhaseReported_doesNotReopen` failed (`script.calls → 2`); `automaticAttempt_marksRetrying_andIgnoresManualRetry` failed (`isRetrying → false`). **GREEN:** unit 50/50 in 3 suites (CLI, after two MCP "result bundle incomplete" errors), UI 6/6 and 5/5 (MCP).

## Apple API sources (AGENTS.md)

Xcode DocumentationSearch, 2026-12-12:
- SwiftUI `OpenURLAction`, `callAsFunction(_:completion:)` (completion reports whether the URL can be opened), `OpenURLAction.Result.discarded/.handled` (a custom handler's result becomes the Bool).
- SwiftUI `fileExporter(isPresented:items:contentTypes:onCompletion:onCancellation:)`; empty `contentTypes` uses the item's `transferRepresentation`.
- UIKit `UIPasteboard.general`, `UIPasteboard.string` (owner-approved UIKit API use, option a).
- Repo precedent: `AccessibilityNotification.Announcement(_:).post()` (InsightsView), `@Environment(\.scenePhase)` + `onChange(of:initial:)`.

## Decisions Made

- Copy Address = UIPasteboard behind `PasteboardWriting` (owner, option a).
- Support address deferred by the owner ("later"); 14-05 records the release blocker.
- Previews in `StartupErrorView+Previews.swift` (eight previews exceed the in-file limit).

## Rulings

1. `task-start` cannot parse the plan's XML `<task>` headings — BASE taken by hand; brief = the plan task read in full. Cost if wrong: none.
2. SupportLinks tests live in `StartupErrorScreenModelTests` (no SupportLinksTests file in the plan; `<automated>` runs only the two classes). Cost if wrong: one file to split later.
3. `ContainerLoader.inFlight` (internal, read-only Task handle) lets tests await retry/automatic attempts without sleeps. Cost if wrong: one extra internal property.
4. `fileExporter` without explicit `contentTypes` (default uses `.data` from the item) — avoids `UniformTypeIdentifiers` in the view. Cost if wrong: none.
5. Previews moved to `StartupErrorView+Previews.swift`. Cost if wrong: none.
6. openURL override as `View.uiTestOpenURLOverride()` (identity in Release) with `UITestOpenURLMode` shared by both builds. Cost if wrong: none.
7. Reviewer "Declined to judge" items stand (sync open on the main actor, tmp copies after a kill, marker field unfilled, placeholder email, visual/copy quality, Share/Save end to end, public Bool log): each belongs to 14-01/14-02/14-04/14-05 or the owner scope change. Cost if wrong: a later plan re-opens it.

## Deviations from Plan

### Auto-fixed Issues

**1. [Rule 1 - Bug] Launch modifiers could re-open the store** — final review Important 1. `.task` and `onChange(of: scenePhase, initial: true)` sit on a `Group` whose member changes with the state, so they may re-fire: a locked store re-opened on every background -> active cycle, low space auto-retried without a foreground return. Fix in the loader (robust whatever SwiftUI does): one-shot initial load, unchanged phase ignored. Commit `65a63d24`.

**2. [Rule 1 - Bug] Retry enabled but ignored during automatic attempts** — final review Important 2. `isRetrying` now set for every attempt. Commit `65a63d24`.

**3. [Rule 3 - Blocking] `.data` needs UniformTypeIdentifiers in the view** — dropped explicit `contentTypes` (Ruling 4).

**Total deviations:** 3. **Impact on plan:** none on scope.

## Issues Encountered

- Xcode auto-extracted the new `String(localized:)` keys into the catalog as empty entries during the first build; values were filled in Task 4 with the catalog's own formatting kept (empty objects `{\n\n    }`, no trailing newline).
- One MCP run was cancelled by a user interaction in Xcode (re-run on owner instruction); two MCP runs returned "result bundle could not be opened"; the CLI run succeeded.

## Deferred minors

- `retryFailedAgain` never clears; a failed manual retry that ends locked while inactive still announces over the blank screen.
- Locked-retry test is weak (retry result unknown); no test for a retry failing locked again or locked active/background cycling.
- Copy Address gives no confirmation or announcement.
- Corrupt body text names "Save a copy" even when no export items exist.
- `StoreCopyExport.items` file checks run from the view body (cached once per error).
- `ContainerLoader.pasteboard` is optional though production always passes one.

## Self-Check: PASSED

- All 12 files in key-files.created exist; the 5 modified files changed.
- Commits 0e307ebf, c97d5755, 208f1c40, 65a63d24 in `git log`.
- Acceptance greps: Task 2 (1, 2, 0, network gate pass), Task 3 (1, 0, 0, 1), Task 4 (0, 0, 26 >= 20, 0, 2, 287 lines).
- Build: succeeded, 0 warnings (GetBuildLog severity warning: 0 entries). No Swift file over 300 lines.
- Privacy: diagnostics hold no path, size, MB, date or description; ContainerLoader logs nothing; no network, no print, no `try!`; the one `catch` in the hooks returns nil for a Debug-only synthetic file.

## User Setup Required

None. Release blocker: the real App Store support address (owner "later", 14-05 tracks it).

## Next Phase Readiness

- 14-04 throws typed `StartupError`s from the coordinator; `ContainerLoader` already maps them to screens and retries. It should fill `StartupDiagnostics.marker` and keep `storeURL` set for corrupt stores (Save a copy needs it).
- 14-05: device checks for the locked variant, Share and Save a copy sheets (A3); record the support-address release blocker in `.claude/context/open-questions.md`; ADR-0017 should cover `PasteboardService` next to `ProtectedDataService`.

---
*Phase: 14-store-recovery-hardening-safety-net*
*Completed: 2026-12-12*
