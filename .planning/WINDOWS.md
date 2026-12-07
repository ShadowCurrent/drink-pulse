---
schema_version: 1
open_count: 13
waived_count: 0
fixed_count: 2
total_count: 15
last_updated: 2026-12-07T11:00:27.351Z
---

# Broken Windows Ledger

> Cross-phase defect register. With `workflow.windows_enforce` enabled, `/gsd-ship` blocks while `open_count > 0`.
> Waive with `gsd-tools windows waive <id> "<reason>"` (reason required).
> Mark fixed with `gsd-tools windows fixed <id>`.

| id | phase | kind | file | line | description | status | reason | recorded_at | resolved_at |
|----|-------|------|------|------|-------------|--------|--------|-------------|-------------|
| 1 | 02 | unmet-truth | drinkpulse/Domain/DrinkTemplate.swift |  | Pre-existing coverage gap predating Phase 2: several Domain/Persistence/Schemas and Domain/DataTransfer files (DrinkTemplate.swift 46%, TemplateRecord.swift 64%, SchemaV1/V2/V3.swift 68-77%, BackupExport/BackupDocument.swift 66-69%, ConsumptionEvent.swift 83%) sit below CLAUDE.md's literal Domain-100% target, though all pure calculation logic (AlcoholUnit, GuidelineChoice+Limits, UnitSystem+Volume, RiskLevel, WeeklySummaryCalculator, etc.) is 100%. Overall app coverage is 93.14% (>=90% met). Not caused by the Swift 6 migration (these files were not touched by 02-01 or 02-02); out of this closure plan's scope to fix. | open |  | 2026-07-27T08:10:20.461Z |  |
| 2 | 06 | deviation | drinkpulseUITests/Features/History/HistoryInteractionUITests.swift |  | File already exceeded the 300-line ceiling before this plan (319 lines); the mandatory additive dataset: parameter on launchApp pushed it to 324. Plan explicitly chose a new file for new tests to avoid growing it further; splitting the pre-existing content is out of this plan's scope. | open |  | 2026-07-31T12:34:41.745Z |  |
| 3 | 07 | unrun-verify | drinkpulse/Features/History/Components/EventContextMenu.swift |  | C14-2 VoiceOver rotor check unrun: confirm Duplicate/Delete appear as VoiceOver Actions on a History row and that Delete presents the confirmation (settles 07-RESEARCH assumption A1) | open |  | 2026-08-03T22:24:25.348Z |  |
| 4 | 07 | unrun-verify | drinkpulse/Features/History/Components/EventRow.swift |  | C14-7 contrast audit unrun: run Accessibility Inspector contrast audit over the History list in light, dark and Increase Contrast; .secondary on .caption/.caption2 over translucent glass is unmeasured, not a confirmed violation | open |  | 2026-08-03T22:24:29.184Z |  |
| 5 | 07 | deviation | drinkpulseUITests/Features/AddDrink/HealthWriteHooksUITests.swift | 109 | PRE-EXISTING failure (not caused by 07-03, proven by A/B against 67725ae): test_healthEnabled_deleteDrink_stillRemovesEvent taps the context menu Delete and expects immediate removal, but 07-01 gated that behind a confirmation dialog. Needs the same update 07-01 applied to HistoryInteractionUITests. | fixed |  | 2026-08-03T22:47:37.358Z | 2026-08-03T22:52:45.872Z |
| 6 | 07 | unrun-verify | drinkpulse/Features/Settings/Components/GuidelinePickerSheet.swift |  | B9-3 human-check: glass card appearance in light/dark and at AX5 not visually verified by executor | open |  | 2026-08-03T22:04:06.361Z |  |
| 7 | 07 | unmet-truth | drinkpulse/Domain |  | Domain layer coverage 89.39% vs CLAUDE.md's 100% per-layer target (15/32 files below 100%); pre-existing, no Domain file touched by phase 07 | open |  | 2026-08-03T23:38:34.629Z |  |
| 8 | 07 | unrun-verify | drinkpulse/Features/History/HistoryListQueryView.swift |  | B10-1 human-check not performed: confirm first frame of an all-outside-window History shows a centered progress indicator, not a blank list, and is replaced by rows without an EndOfListFooter flicker | open |  | 2026-08-03T23:38:34.727Z |  |
| 9 | 07 | deviation | drinkpulse/Features/History/HistoryListQueryView.swift |  | WR-01 fix (section-cache staleness on in-place consumptionDate edit) is shipped and verified against the full 705-test regression suite, but has no dedicated UI-test regression proof. A precise repro needs XCUITest to drive EditEventView's DatePicker (edit an event's date so the day-section changes while its sort rank does not), and this codebase has zero prior precedent for automating that specific control -- attempting one blind risked a flaky or silently-wrong test. Logged honestly rather than shipped as false coverage. | open |  | 2026-08-04T00:57:30.623Z |  |
| 10 | 07 | deviation | drinkpulse/Features/History/Components/EventRowStrings.swift | 36 | 07-REVIEW WR-02: accessibility label embeds literal English ("percent ABV", "logged at") outside String(localized:), violating CLAUDE.md's all-strings-localized rule. Not fixed in this phase; logged so it is visible to the ship gate. | open |  | 2026-08-04T01:31:57.814Z |  |
| 11 | 07 | deviation | drinkpulse/Features/History/Components/HistoryCalendarView.swift | 18 | 07-REVIEW WR-03: dailyLimit's 20-gram no-profile fallback is an unnamed magic number. Not fixed in this phase; logged so it is visible to the ship gate. | open |  | 2026-08-04T01:31:57.914Z |  |
| 12 | 11 | unmet-truth | .planning/phases/11-ios-27-release-verification/11-EVIDENCE.md |  | MOD-04: Release device build holds 1 app-owned warning (iPad interface orientations validation notice from Info.plist); owner decision pending | fixed |  | 2026-11-14T12:22:54.934Z | 2026-11-14T12:29:37.074Z |
| 13 | 12 | deviation | drinkpulseTests/Domain/Persistence/StoreFailureFixtureTests.swift |  | 12-01 RED evidence: Xcode MCP RunSomeTests console log is not a classifier-supported format (INVALID_RED invalid_record); CLAUDE.md bars xcodebuild on the main checkout, so RED was assessed manually from the xcresult | open |  | 2026-12-07T10:39:05.896Z |  |
| 14 | 12 | deviation | drinkpulseTests/Domain/Persistence/MigrationPropertyCoverageGuardTests.swift |  | 12-02 Task 2 had no natural RED (guard helpers built in the Task 1 tracer); RED replaced by a reverted mutation run; RED evidence for all tasks assessed by hand from Xcode MCP xcresult (classifier cannot parse MCP output) | open |  | 2026-12-07T10:47:33.807Z |  |
| 15 | 12 | deviation | drinkpulseTests/Domain/Persistence/StoreErrorShapeTests.swift |  | 12-03 RED evidence assessed manually from xcresult (MCP reporter unsupported by tdd-red-evidence classifier); Task 3 probe tests are characterization of existing reader with no RED run | open |  | 2026-12-07T11:00:27.351Z |  |

````json
[
  {
    "id": 1,
    "kind": "unmet-truth",
    "phase": "02",
    "file": "drinkpulse/Domain/DrinkTemplate.swift",
    "line": null,
    "description": "Pre-existing coverage gap predating Phase 2: several Domain/Persistence/Schemas and Domain/DataTransfer files (DrinkTemplate.swift 46%, TemplateRecord.swift 64%, SchemaV1/V2/V3.swift 68-77%, BackupExport/BackupDocument.swift 66-69%, ConsumptionEvent.swift 83%) sit below CLAUDE.md's literal Domain-100% target, though all pure calculation logic (AlcoholUnit, GuidelineChoice+Limits, UnitSystem+Volume, RiskLevel, WeeklySummaryCalculator, etc.) is 100%. Overall app coverage is 93.14% (>=90% met). Not caused by the Swift 6 migration (these files were not touched by 02-01 or 02-02); out of this closure plan's scope to fix.",
    "status": "open",
    "reason": "",
    "recorded_at": "2026-07-27T08:10:20.461Z",
    "resolved_at": null
  },
  {
    "id": 2,
    "kind": "deviation",
    "phase": "06",
    "file": "drinkpulseUITests/Features/History/HistoryInteractionUITests.swift",
    "line": null,
    "description": "File already exceeded the 300-line ceiling before this plan (319 lines); the mandatory additive dataset: parameter on launchApp pushed it to 324. Plan explicitly chose a new file for new tests to avoid growing it further; splitting the pre-existing content is out of this plan's scope.",
    "status": "open",
    "reason": "",
    "recorded_at": "2026-07-31T12:34:41.745Z",
    "resolved_at": null
  },
  {
    "id": 3,
    "kind": "unrun-verify",
    "phase": "07",
    "file": "drinkpulse/Features/History/Components/EventContextMenu.swift",
    "line": null,
    "description": "C14-2 VoiceOver rotor check unrun: confirm Duplicate/Delete appear as VoiceOver Actions on a History row and that Delete presents the confirmation (settles 07-RESEARCH assumption A1)",
    "status": "open",
    "reason": "",
    "recorded_at": "2026-08-03T22:24:25.348Z",
    "resolved_at": null
  },
  {
    "id": 4,
    "kind": "unrun-verify",
    "phase": "07",
    "file": "drinkpulse/Features/History/Components/EventRow.swift",
    "line": null,
    "description": "C14-7 contrast audit unrun: run Accessibility Inspector contrast audit over the History list in light, dark and Increase Contrast; .secondary on .caption/.caption2 over translucent glass is unmeasured, not a confirmed violation",
    "status": "open",
    "reason": "",
    "recorded_at": "2026-08-03T22:24:29.184Z",
    "resolved_at": null
  },
  {
    "id": 5,
    "kind": "deviation",
    "phase": "07",
    "file": "drinkpulseUITests/Features/AddDrink/HealthWriteHooksUITests.swift",
    "line": 109,
    "description": "PRE-EXISTING failure (not caused by 07-03, proven by A/B against 67725ae): test_healthEnabled_deleteDrink_stillRemovesEvent taps the context menu Delete and expects immediate removal, but 07-01 gated that behind a confirmation dialog. Needs the same update 07-01 applied to HistoryInteractionUITests.",
    "status": "fixed",
    "reason": "",
    "recorded_at": "2026-08-03T22:47:37.358Z",
    "resolved_at": "2026-08-03T22:52:45.872Z"
  },
  {
    "id": 6,
    "kind": "unrun-verify",
    "phase": "07",
    "file": "drinkpulse/Features/Settings/Components/GuidelinePickerSheet.swift",
    "line": null,
    "description": "B9-3 human-check: glass card appearance in light/dark and at AX5 not visually verified by executor",
    "status": "open",
    "reason": "",
    "recorded_at": "2026-08-03T22:04:06.361Z",
    "resolved_at": null
  },
  {
    "id": 7,
    "kind": "unmet-truth",
    "phase": "07",
    "file": "drinkpulse/Domain",
    "line": null,
    "description": "Domain layer coverage 89.39% vs CLAUDE.md's 100% per-layer target (15/32 files below 100%); pre-existing, no Domain file touched by phase 07",
    "status": "open",
    "reason": "",
    "recorded_at": "2026-08-03T23:38:34.629Z",
    "resolved_at": null
  },
  {
    "id": 8,
    "kind": "unrun-verify",
    "phase": "07",
    "file": "drinkpulse/Features/History/HistoryListQueryView.swift",
    "line": null,
    "description": "B10-1 human-check not performed: confirm first frame of an all-outside-window History shows a centered progress indicator, not a blank list, and is replaced by rows without an EndOfListFooter flicker",
    "status": "open",
    "reason": "",
    "recorded_at": "2026-08-03T23:38:34.727Z",
    "resolved_at": null
  },
  {
    "id": 9,
    "kind": "deviation",
    "phase": "07",
    "file": "drinkpulse/Features/History/HistoryListQueryView.swift",
    "line": null,
    "description": "WR-01 fix (section-cache staleness on in-place consumptionDate edit) is shipped and verified against the full 705-test regression suite, but has no dedicated UI-test regression proof. A precise repro needs XCUITest to drive EditEventView's DatePicker (edit an event's date so the day-section changes while its sort rank does not), and this codebase has zero prior precedent for automating that specific control -- attempting one blind risked a flaky or silently-wrong test. Logged honestly rather than shipped as false coverage.",
    "status": "open",
    "reason": "",
    "recorded_at": "2026-08-04T00:57:30.623Z",
    "resolved_at": null
  },
  {
    "id": 10,
    "kind": "deviation",
    "phase": "07",
    "file": "drinkpulse/Features/History/Components/EventRowStrings.swift",
    "line": 36,
    "description": "07-REVIEW WR-02: accessibility label embeds literal English (\"percent ABV\", \"logged at\") outside String(localized:), violating CLAUDE.md's all-strings-localized rule. Not fixed in this phase; logged so it is visible to the ship gate.",
    "status": "open",
    "reason": "",
    "recorded_at": "2026-08-04T01:31:57.814Z",
    "resolved_at": null
  },
  {
    "id": 11,
    "kind": "deviation",
    "phase": "07",
    "file": "drinkpulse/Features/History/Components/HistoryCalendarView.swift",
    "line": 18,
    "description": "07-REVIEW WR-03: dailyLimit's 20-gram no-profile fallback is an unnamed magic number. Not fixed in this phase; logged so it is visible to the ship gate.",
    "status": "open",
    "reason": "",
    "recorded_at": "2026-08-04T01:31:57.914Z",
    "resolved_at": null
  },
  {
    "id": 12,
    "kind": "unmet-truth",
    "phase": "11",
    "file": ".planning/phases/11-ios-27-release-verification/11-EVIDENCE.md",
    "line": null,
    "description": "MOD-04: Release device build holds 1 app-owned warning (iPad interface orientations validation notice from Info.plist); owner decision pending",
    "status": "fixed",
    "reason": "",
    "recorded_at": "2026-11-14T12:22:54.934Z",
    "resolved_at": "2026-11-14T12:29:37.074Z",
    "milestone": "v1.4"
  },
  {
    "id": 13,
    "kind": "deviation",
    "phase": "12",
    "file": "drinkpulseTests/Domain/Persistence/StoreFailureFixtureTests.swift",
    "line": null,
    "description": "12-01 RED evidence: Xcode MCP RunSomeTests console log is not a classifier-supported format (INVALID_RED invalid_record); CLAUDE.md bars xcodebuild on the main checkout, so RED was assessed manually from the xcresult",
    "status": "open",
    "reason": "",
    "recorded_at": "2026-12-07T10:39:05.896Z",
    "resolved_at": null,
    "milestone": "v1.5"
  },
  {
    "id": 14,
    "kind": "deviation",
    "phase": "12",
    "file": "drinkpulseTests/Domain/Persistence/MigrationPropertyCoverageGuardTests.swift",
    "line": null,
    "description": "12-02 Task 2 had no natural RED (guard helpers built in the Task 1 tracer); RED replaced by a reverted mutation run; RED evidence for all tasks assessed by hand from Xcode MCP xcresult (classifier cannot parse MCP output)",
    "status": "open",
    "reason": "",
    "recorded_at": "2026-12-07T10:47:33.807Z",
    "resolved_at": null,
    "milestone": "v1.5"
  },
  {
    "id": 15,
    "kind": "deviation",
    "phase": "12",
    "file": "drinkpulseTests/Domain/Persistence/StoreErrorShapeTests.swift",
    "line": null,
    "description": "12-03 RED evidence assessed manually from xcresult (MCP reporter unsupported by tdd-red-evidence classifier); Task 3 probe tests are characterization of existing reader with no RED run",
    "status": "open",
    "reason": "",
    "recorded_at": "2026-12-07T11:00:27.351Z",
    "resolved_at": null,
    "milestone": "v1.5"
  }
]
````
