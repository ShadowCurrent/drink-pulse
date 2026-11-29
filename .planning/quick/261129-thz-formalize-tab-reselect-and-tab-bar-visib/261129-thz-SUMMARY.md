---
phase: quick-261129-thz
plan: 01
subsystem: shell
tags: [uikit, tab-bar, review, tests, docs]
requires: []
provides:
  - Review record for d940ba83..a7fc341f (tab reselect, tab bar visibility)
  - Unit tests for the TabBarVisibility reveal path and the scroller candidate filters
affects: [docs/architecture.md, README.md, .claude/context]
key-files:
  created:
    - drinkpulseTests/Features/Shell/FakeTransitionCoordinator.swift
  modified:
    - drinkpulseTests/Features/Shell/TabBarVisibilityTests.swift
    - drinkpulseTests/Features/Shell/TabReselectScrollerTests.swift
    - README.md
    - docs/architecture.md
    - docs/DEVLOG.md
    - .claude/context/current-focus.md
    - .claude/context/open-questions.md
decisions:
  - No production code changed; findings recorded for the owner
  - Scoped Xcode MCP runs only; no full suite
metrics:
  completed: 2026-11-29
status: complete
commits: 3
plan_head_before: dc48a955f9b5ad0d99b6336b7658c40ef2198ed1
plan_head_after: 92d1f1c75f6f5591a6db5ef745546abefac478b1
actuals:
  tasks: 3
  commits: 3
---

# Phase quick-261129-thz Plan 01: Formalize tab reselect and tab bar visibility Summary

Review, test-gap fill, scoped verification and living-docs pass for the owner-approved work on `main` (d940ba83..a7fc341f). No behavior change: `git diff dc48a955 -- drinkpulse` is empty.

## Apple documentation consulted

All through Xcode MCP `DocumentationSearch`. Availability: every symbol resolves in the iOS 27 SDK documentation and the app builds against the iOS 27.0 deployment target; the search pages did not print per-symbol introduction versions, so none are quoted.

| API | Source finding | Rationale |
|-----|----------------|-----------|
| `UITabBarController.setTabBarHidden(_:animated:)`, `isTabBarHidden` | Listed under "Customizing the tab bar appearance"; changes the active tab bar visibility with optional animation | Used as the single applier of the recomputed state |
| `UIViewControllerTransitionCoordinator.animateAlongsideTransition(in:animation:completion:)` | Runs animations in a view outside the container view, with the transition's attributes; returns false when the animation cannot be queued, and "the completion block can still run even when this method returns false" | Matches the `started == false` branch (settle at once) and the completion owning the outcome; an interactive pop drives the animation by its progress |
| `UIViewControllerTransitionCoordinatorContext` | Members: `isCancelled`, `isInteractive`, `initiallyInteractive`, `isAnimated`, `isInterruptible`, `percentComplete`, `transitionDuration`, `completionCurve`, `completionVelocity`, `presentationStyle`, `targetTransform`, `containerView`, `viewController(forKey:)`, `view(forKey:)` | Member list for the test fake |
| `UITabBarControllerDelegate.tabBarController(_:shouldSelectTab:)` | "Asks the delegate whether the specified tab should be made active" | Used as the hook that sees a tap on the selected tab; always returns true |
| `UIScene.willEnterForegroundNotification` | Posted before a scene moves to the foreground, scene in `object` | Trigger for the recompute |
| `NotificationCenter.addObserver(_:selector:name:object:)` | From iOS 9 an observer added this way need not be removed | No deinit removal needed; `object: nil` observes every scene (harmless for one shell) |
| `UIAccessibility.isReduceMotionEnabled` | Boolean Reduce Motion state | Reveal drops the slide when on |
| HIG Tab bars, Best practices | "Make sure the tab bar is visible when people navigate to different sections of your app ... The exception is when a modal view covers the tab bar" | Confirms the Edit Drink / Settings picker hiding is an owner override (decided, not a finding) |

## Review checks (a) to (j)

- (a) 300-line ceiling: pass. Largest touched file `RootShellView.swift` 263 lines; the other 13 are at most 187.
- (b) Force-unwrap / try-bang in added production lines: none. The `try!` at `RootShellView.swift` line 257 is in the preview block and predates the diff (diff adds 0).
- (c) Logging: no `print`; `Logger(subsystem: "com.drinkpulse.app", category: "Shell")`; the only value is the Bool hidden state at `.debug`. No PII (threat T-01 mitigated).
- (d) No empty catch and no `try?` in the touched Shell and History header files.
- (e) Swift 6 concurrency: the module sets `SWIFT_DEFAULT_ACTOR_ISOLATION = MainActor`, so the enum statics and closures are main-actor; the explicit `@MainActor` on `revealing` is redundant but harmless. Build has no concurrency warnings.
- (f) Accessibility: the bar is a system control and scales with Dynamic Type; Reduce Motion is honored (fade only); the sync controller is `accessibilityHidden`. The transparent bar stays in the accessibility tree during the reveal; unverified, finding (c) in open-questions.
- (g) UI tests: they match only app-rendered English labels and stable identifiers (`BackButton`), use no system UI matching, and add no test hook beyond existing launch arguments.
- (h) `HistoryHostingController` repeats the two overrides of `TabBarVisibilitySync.Controller`: duplication of four lines, not a defect, no finding.
- (i) `revealing` always empties: the completion removes the key, and the not-started path removes it; covered by the new in-flight and not-started tests.
- (j) "innermost" claim: true only along one chain; with sibling pushed navigation controllers the later sibling wins. Finding (b).
- Test names and placement: tests mirror the source tree, new tests use Swift Testing, names describe behavior.

## Findings for the owner (none fixed)

All recorded in `.claude/context/open-questions.md`, section "Tab reselect and tab bar visibility".

1. Comment only: `TabBarVisibility.swift` line 6 says Settings pickers hide the bar only at accessibility sizes; the guideline picker pushes at every size (`GuidelineSection.swift` line 35). Living docs fixed here; production comment left.
2. Low: `TabReselect.pushedNavigationController` sibling and nested-under-pushed cases (no such layout today).
3. Low, unverified: bar not hidden from VoiceOver while transparent during the reveal.
4. Decisions: ADR for the HIG deviation (Edit Drink, Settings pickers); keep or drop the unreachable pop-to-root path; trial branch `trial/swiftui-tabview` (03fc1fb).

## Tests added

All in the owner-listed unit suites plus one test-only helper file.

- `FakeTransitionCoordinator` (new, 64 lines): scripted coordinator and context.
- `TabBarVisibilityTests` (+8): update leaves a visible bar untouched; animated hide without coordinator; reveal not started shows at once, opaque and tappable; no reveal when not animated; reveal transparent and inert until the transition ends; cancelled reveal over a pushed screen hides again; update ignored while a reveal is in flight and works afterwards; shell hides the bar when it appears over a pushed screen; shell shows a stale hidden bar on scene foreground.
- `TabReselectScrollerTests` (+2): disabled and near-transparent scroll views skipped; scroll view under a hidden parent skipped.
- Excluded as UIKit glue (recorded): Reduce Motion branch, progress-driven fade during a real swipe, `shouldSelectTab` (covered by `test_reselectingSelectedTab_scrollsPageBackToTop`).

## Test evidence

Xcode MCP only, simulator iPhone 18 Pro, iOS 27.2. Build for testing: succeeded, 0 warnings (build log warnings empty, apart from the toolchain's AppIntents metadata note); `XcodeRefreshCodeIssuesInFile` reported 0 issues for all 7 changed production files and all changed test files.

| Run | Classes | Result |
|-----|---------|--------|
| 1 (unit, final) | TabBarVisibilityTests, TabReselectTests, TabReselectScrollerTests | 28 passed, 0 failed (first run before the last two tests: 26/26) |
| 2 (UI) | UIKitTabShellUITests | 7 passed, 0 failed |
| 3 (UI) | EditDrinkPushUITests | 6 passed, 0 failed |

No `RunAllTests`, no `xcodebuild`, no physical device.

## Docs

- Changed: `docs/architecture.md` (Settings picker wording), `README.md` (Shell line), `.claude/context/current-focus.md`, `.claude/context/open-questions.md`, `docs/DEVLOG.md` (one appended entry).
- Confirmed unchanged: `.planning/PROJECT.md`, `docs/domain.md` (no domain or scope change), `.planning/ROADMAP.md`, ADRs, plans, `.planning/STATE.md`.
- The appended DEVLOG entry says UI tests "use no test hook"; precisely, they add none and use launch arguments only. DEVLOG is append-only, so it was not edited.

## Deviations from Plan

None. Commits were made on `main` because the project works on `main` with `branching_strategy: none` and the owner's instruction named `main`.

## Commits

- 1aac97d8 test(shell): cover the tab bar reveal path and scroller candidate filters
- 02413a35 test(shell): shell shows or hides the bar on appearing and on scene foreground
- 92d1f1c7 docs: formalize tab reselect and tab bar visibility, findings and DEVLOG

## Self-Check: PASSED

Files exist, commits are ancestors of HEAD, `git diff dc48a955 -- drinkpulse` is empty, no Swift file over 300 lines.
