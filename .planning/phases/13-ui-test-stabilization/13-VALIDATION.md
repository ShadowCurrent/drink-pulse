---
phase: "13"
slug: "ui-test-stabilization"
# status lifecycle: draft (seeded by plan-phase) → validated (set by validate-phase §6)
# audit-milestone §5.5 distinguishes NOT-VALIDATED (draft) from PARTIAL (validated + nyquist_compliant: false) (#2117)
status: draft
nyquist_compliant: false
wave_0_complete: false
created: "2026-12-07"
---

# Phase 13 — Validation Strategy

> Per-phase validation contract for feedback sampling during execution.

---

## Test Infrastructure

| Property | Value |
|----------|-------|
| **Framework** | XCTest/XCUITest (`drinkpulseUITests`), Swift Testing (`drinkpulseTests`) |
| **Config file** | `drinkpulse.xcodeproj/xcshareddata/xcschemes/drinkpulse.xcscheme` (UI testable serial) |
| **Quick run command** | Xcode MCP `RunSomeTests` with one explicit `drinkpulseUITests` class or `Class/method()` id per call |
| **Full suite command** | Never started by an agent. `RunAllTests` is proposed to the owner at phase end |
| **Estimated runtime** | ~60–300 seconds per UI class run |

---

## Sampling Rate

- **After every task commit:** run the touched UI class(es) with `RunSomeTests`, one class per call; check the active destination (iPhone 18 Pro) and the bundle `deviceName`.
- **After every plan wave:** run every class touched in the wave, one per call; run `drinkpulseTests` scoped classes for any app-side change (`UITestSeed` reset, D-08 fix, D-09 product fix).
- **Before `/gsd-verify-work`:** every `13-TRIAGE.md` row at its post-fix threshold (3/3 deterministic, 5/5 timing and D1); full suite proposed to the owner, not started.
- **Max feedback latency:** one UI class run (~300 s).

---

## Per-Task Verification Map

Filled by the planner per task. Requirement → test map from research:

| Requirement | Behavior | Test Type | Automated Command | File Exists | Status |
|-------------|----------|-----------|-------------------|-------------|--------|
| UIT-01 | Each listed test has 3 isolated results and a class in `13-TRIAGE.md` | process + MCP runs | `RunSomeTests` x3 per id; `xcrun xcresulttool get test-results summary --path <bundle>`; `grep -c` of ids in `13-TRIAGE.md` | ❌ W0 (`13-TRIAGE.md`) | ⬜ pending |
| UIT-02 | Every listed test green in isolation; no blanket skip | UI | `RunSomeTests` per id (3/3, timing and D1 5/5); class run for order-dependent fixes; thresholds enforced by `bash .planning/phases/13-ui-test-stabilization/13-runs-gate.sh <N> '<glob>'` (exactly N summaries per test id, each `result` Passed, `failedTests` 0, no skipped test, deviceName iPhone 18 Pro; `latest` mode for regression class runs); `git diff` shows no new `XCTSkip` and no scheme skip node | ✅ | ⬜ pending |
| UIT-02 (SC3) | Visual defects fixed in the product | UI audit | `EditDrinkAccessibilityAuditUITests`, `SettingsAccessibilityAuditUITests`, History/Dashboard audit classes, one class per call; preview render per owner checkpoint | ✅ | ⬜ pending |
| UIT-03 | No localized-label system-UI query | grep + UI | `grep -rn "XCUIApplication()" drinkpulseUITests` outside the helper returns nothing; grep audit table in `13-TRIAGE.md`; Polish suite green | ❌ W0 (helper, Polish suite) | ⬜ pending |
| D-13/D-16 side effects | `en_US` does not break week/unit tests | UI | Insights, Dashboard and onboarding classes, one class per call | ✅ | ⬜ pending |

*Status: ⬜ pending · ✅ green · ❌ red · ⚠️ flaky*

---

## Wave 0 Requirements

- [ ] `.planning/phases/13-ui-test-stabilization/13-TRIAGE.md` — ledger with D-05 columns
- [ ] `drinkpulseUITests/Features/Shell/` shared English launch helper and runner calendar helper
- [ ] Small Polish-locale UI suite
- [ ] Split `AccessibilityAuditSupport.swift` (287 lines) before adding the exemption counter

---

## Manual-Only Verifications

| Behavior | Requirement | Why Manual | Test Instructions |
|----------|-------------|------------|-------------------|
| Variant choice per visual defect | UIT-02 (D-09) | Owner design decision | Executor presents 1–2 variants with a preview render; owner picks |
| Approval of each narrowed exemption | UIT-02 (D-10) | Owner decision D13-xx | Evidence (Inspector/render) shown; owner approves the id |

---

## Validation Sign-Off

- [ ] All tasks have `<automated>` verify or Wave 0 dependencies
- [ ] Sampling continuity: no 3 consecutive tasks without automated verify
- [ ] Wave 0 covers all MISSING references
- [ ] No watch-mode flags
- [ ] Feedback latency < 300s
- [ ] `nyquist_compliant: true` set in frontmatter

**Approval:** pending
