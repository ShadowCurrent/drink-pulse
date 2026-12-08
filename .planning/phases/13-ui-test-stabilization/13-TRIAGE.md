# Phase 13 — UI-test triage ledger

Single source of evidence for Phase 13 (UIT-01, UIT-02). Every row is backed by result-bundle summaries
saved under the git-ignored `build/p13/summaries/` folder. Results come from the `.xcresult` bundle
(`xcrun xcresulttool get test-results summary`), never from the MCP counts. The ledger holds test ids,
pass/fail, counts, device name, dates and element keys only (no drink values, notes or timestamps).

## Baseline

| Field | Value |
|-------|-------|
| Run date | 2026-12-08 (Tuesday) |
| Xcode | Xcode 27.2, build 27B52 (`xcodebuild -version`) |
| Simulator | iPhone 18 Pro, iOS 27.2 (UDID read with `xcrun simctl list devices booted`) |
| AppleLocale | `pl_DE` (`xcrun simctl spawn <udid> defaults read -g AppleLocale`) |
| AppleLanguages | `(pl-DE, en-DE, de-DE)` (`xcrun simctl spawn <udid> defaults read -g AppleLanguages`) |
| Runner | Xcode MCP `RunSomeTests`, target `drinkpulseUITests`, one test id per call, active destination checked with `XcodeListRunDestinations` before every run |
| Note | All runs in this ledger before plan 13-03 happen before the English launch helper (D-13): the app and the runner use the Polish system baseline |

## Legend

Classes:

- **deterministic defect** — fails 0 of 3 isolated runs for one cause (in the test or in the product).
- **crash** — 0 of 3 because the app or the test runner crashed.
- **timing** — passes 1 or 2 of 3 isolated runs.
- **order-dependent** — passes 3 of 3 in isolation, fails in a class run (D-06).
- **locale-dependent** — red under the Polish baseline, green under the English launch helper (plan 13-03).
- **not reproduced** — passes 3 of 3 in isolation and in its class run; the row stays, with the evidence.
- **removed** — the test no longer exists; no runs (D-18).
- **pending** — not run yet; the action column says where it is triaged.

Boundary rule: 0/3 passes = deterministic defect (crash if the app or runner crashed); 1-2/3 = timing;
3/3 isolated but red in a class run = order-dependent; red under the Polish baseline and green under the
English helper = locale-dependent.

Thresholds after a fix: deterministic defect 3 of 3; timing and the D1 methods 5 of 5 (D-07, D-17).

Run notation: `P` = passed, `F` = failed (bundle `result`), each with its run date. A failure is
classified only after reading its failure message (`test-details`) and failure attachments
(`export attachments --only-failures`).

## Inventory (D-02)

One run per ungated audit class, one class per MCP call. `AccessibilityAuditUITests` (gated by
`DP_RUN_A11Y_AUDIT`, D11-26) and `SheetDismissTabSwitchUITests` (D1) are not run here.

| audit class | result | red methods | issue keys | summary file |
|-------------|--------|-------------|------------|--------------|

## Triage (D-05)

| test id | run 1 | run 2 | run 3 | class | root cause | action | post-fix | xcresult ref |
|---------|-------|-------|-------|-------|------------|--------|----------|--------------|
| AddDrinkTypeListUITests/test_step1_showsSections_andNoRecent_whenNoHistory() | F (2026-12-08 Tue) | F (2026-12-08 Tue) | F (2026-12-08 Tue) | deterministic defect (test) | Confirmed: every run fails at `AddDrinkTypeListUITests.swift:35`, `XCTAssertFalse failed - Recent must be hidden when there is no history`; the sections assertions before it pass. `launch()` passes no `-dp_uitest_dataset`, so `UITestSeed.seedFixtures` inserts its default event dated now and the Recent section exists. No failure screenshot is attached (export `--only-failures` found no matching attachments) | fix in test (plan 13-11): launch with `-dp_uitest_dataset empty` (`UITestSeed.seedEmptyFixture`) | — | iPhone 18 Pro, Failed x3, `build/p13/summaries/13-01-AddDrinkTypeListUITests.test_step1_showsSections_andNoRecent_whenNoHistory-r1.json` to `-r3.json` |
| InsightsUITests/test_heroCard_holdsHeight_whenSwitchingToAllTimeScope() | — | — | — | removed | removed in 2370b520 (plan 0046) | none (D-18: DL-T01 closed) | — | — |
| SheetDismissTabSwitchUITests/test_sheetCancelThenTabSwitch_cycle_staysNavigable_recordsFrameDeltas() | — | — | — | pending | D1 simulator crash (gated by `skipUnlessFlashHarnessEnabled()`) | gated: triage in plan 13-15 at 5 of 5 (D-17) | — | — |
| SheetDismissTabSwitchUITests/test_sheetCancelThenTabSwitch_emptyStore_recordsFrameDeltas() | — | — | — | pending | D1 simulator crash (gated by `skipUnlessFlashHarnessEnabled()`) | gated: triage in plan 13-15 at 5 of 5 (D-17) | — | — |

## Deferred observations

- 2026-12-08: one MCP `RunSomeTests` result bundle (the first run-2 call of the AddDrinkTypeList test,
  MCP state Failed) was never finalized by Xcode (no `Info.plist`, only `Data` and `Staging`), so
  `xcresulttool` could not open it. The run was repeated and the repeated bundle is the counted run 2.
  Later reads wait for `Info.plist` before opening a bundle.
