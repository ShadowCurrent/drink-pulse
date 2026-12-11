---
phase: "13"
slug: "ui-test-stabilization"
status: verified
# threats_open = count of OPEN threats at or above workflow.security_block_on severity (the blocking gate)
threats_open: 0
asvs_level: 1
created: "2026-12-11"
---

# Phase 13 — Security

> Per-phase security contract: threat register, accepted risks, and audit trail.

---

## Trust Boundaries

| Boundary | Description | Data Crossing |
|----------|-------------|---------------|
| simulator result bundle -> repository | Failure screenshots and bundles can show seeded drink data | Seeded fixture data (no real PII); only ids, counts, element keys may cross |
| MCP run destination -> evidence | A run on the wrong destination can report green for tests that never ran on the simulator | Test verdicts |
| test runner -> app launch arguments | Launch arguments enter the app's argument domain and override stored defaults | Locale and test-mode flags |
| launch arguments -> app defaults | `-dp_uitest` turns on test-only seeding and resets in the app process | Test-only UserDefaults keys |
| edit form -> stored ConsumptionEvent | An edit save rewrites a user's health record | Health data (consumption events) |
| app -> out-of-process document picker | Export test writes a backup of seeded fixtures into simulator Files storage | Seeded fixture backup (no real PII) |
| local experiments -> repository | Elimination experiments and scratch previews edit sources temporarily | Source code |
| shared design components -> several screens | A shared component change reaches every screen that renders it | UI layout/contrast |
| audit issue handler -> test verdict | An exemption turns a real accessibility finding into a warning | Accessibility verdicts |
| un-gated crash-prone tests -> shared UI gate | A crashing test makes the whole gate untrustworthy | Test verdicts |
| agent -> owner-controlled long runs | The full suite occupies the simulator for ~25 minutes | Simulator time |

---

## Threat Register

| Threat ID | Category | Component | Severity | Disposition | Mitigation | Status |
|-----------|----------|-----------|----------|-------------|------------|--------|
| T-13-01 | Information disclosure | 13-TRIAGE.md, build/p13/ | medium | mitigate | `build/` git-ignored (`.gitignore:54`); `git status --porcelain -- build` empty; ledger holds ids/counts/keys | closed |
| T-13-02 | Repudiation | MCP RunSomeTests evidence | high | mitigate | All 201 `build/p13/summaries/*.json` carry `deviceName` "iPhone 18 Pro" (`grep -L` = 0) | closed |
| T-13-03 | Information disclosure | build/p13/attach, 13-TRIAGE.md | medium | mitigate | Attachments under git-ignored `build/`; ledger records `type=`/`element=` keys only | closed |
| T-13-04 | Repudiation | audit run evidence | high | mitigate | Same device gate as T-13-02; `13-runs-gate.sh:72-74` rejects non-iPhone 18 Pro summaries | closed |
| T-13-05 | Tampering | UITestLaunch.dpSetLocale | medium | mitigate | Replace semantics in `UITestLaunch.swift:31-45`; `UITestLaunchTests.swift` and `OnboardingLocaleDefaultUITests.swift` present | closed |
| T-13-06 | Tampering | shared helper scope | low | mitigate | `UITestLaunch.swift` sets only `-AppleLanguages`/`-AppleLocale`; no `dp_color_scheme` | closed |
| T-13-07 | Information disclosure | Polish export round trip | low | accept | See Accepted Risks Log AR-13-01 | closed |
| T-13-08 | Spoofing | system-UI matching by label | medium | mitigate | `ExportUITests.swift:52,157-172` matches system UI by identifier (`FullDocumentManagerViewControllerNavigationBar`) and index; label queries only on app-owned strings | closed |
| T-13-09 | Tampering | UITestSeed.resetTransientDefaults | high | mitigate | `UITestSeed.swift:81-82` DEBUG body behind `guard isActive`; Release stub empty at `:287` | closed |
| T-13-10 | Tampering | EditEventView+Actions.save | high | mitigate | `EditEventView+Actions.swift:27-28` keeps `event.touch()` and `HealthWriteHooks.update`; no schema change | closed |
| T-13-11 | Denial of service | ExportUITests wait | low | accept | See Accepted Risks Log AR-13-02 | closed |
| T-13-12 | Tampering | scratch previews, elimination experiments | medium | mitigate | `git status --porcelain -- drinkpulse drinkpulseUITests` empty | closed |
| T-13-13 | Elevation of privilege | exemption scope | high | mitigate | Every exemption cites an owner D13-xx id (D13-01..06) recorded in `STATE.md:208-216` | closed |
| T-13-14 | Tampering | shared views (DrinkServingSection) | medium | mitigate | 13-13-SUMMARY: eight functional classes 47/47 plus AddDrinkAccessibilityAuditUITests 6/6 after change | closed |
| T-13-15 | Information disclosure | previews with mock data | low | accept | See Accepted Risks Log AR-13-03 | closed |
| T-13-16 | Elevation of privilege | exemption closures, exemptElementKeys | high | mitigate | Scoped exemptions (`SettingsAuditExemptions.swift`, `EditDrinkAccessibilityAuditUITests.swift:38`) cite D13 ids matching STATE.md; hits logged as warnings (`AccessibilityAuditOcclusion.swift:132-149`) | closed |
| T-13-17 | Repudiation | D11-31 opt-ins | medium | mitigate | Each kept opt-in has a dated evidence comment ("D11-31 kept (13-12, 2026-12-10)") | closed |
| T-13-18 | Denial of service | SheetDismissTabSwitchUITests guard removal | high | mitigate | Guard removed (17844adb) only after 5/5 explicit-id runs per method, 10/10 total (D-17); 13-15-SUMMARY:30-32 | closed |
| T-13-19 | Elevation of privilege | RunAllTests | medium | mitigate | Full suite run owner-approved (DEVLOG 2026-12-11 01:10 entry) | closed |
| T-13-20 | Information disclosure | DEVLOG and docs | low | mitigate | Docs record ids, counts and decisions only; result bundles stay in git-ignored `build/` | closed |
| T-13-21 | Repudiation | run evidence for regression classes | medium | mitigate | `13-runs-gate.sh` reads `result`, `failedTests`, `deviceName` from each summary | closed |
| T-13-22 | Tampering | scripted substitution (plan 13-04) | low | mitigate | 0 bare `XCUIApplication()` outside the helper in `drinkpulseUITests` | closed |
| T-13-23 | Tampering | scripted substitution (plan 13-05) | low | mitigate | Same whole-target bare-initializer gate (0) | closed |
| T-13-24 | Tampering | scripted substitution (plan 13-06) | low | mitigate | Same whole-target bare-initializer gate (0) | closed |
| T-13-25 | Tampering | scripted substitution (plan 13-07) | low | mitigate | Same gate (0); Export file holds `-dp_uitest` fixtures only | closed |
| T-13-26 | Denial of service | SheetDismissTabSwitchUITests (D1 crash) | medium | mitigate | No 13-08 SheetDismissTabSwitch summary exists in `build/p13/summaries` | closed |
| T-13-27 | Tampering | whole-target migration completeness | medium | mitigate | 0 bare initializers outside helper; 182 helper call sites (>= 78) | closed |
| T-13-SC | Tampering | package installs | low | accept | See Accepted Risks Log AR-13-04 | closed |

*Status: open · closed · open — below high threshold (non-blocking)*
*Severity: critical > high > medium > low — only open threats at or above workflow.security_block_on count toward threats_open*
*Disposition: mitigate (implementation required) · accept (documented risk) · transfer (third-party)*

---

## Accepted Risks Log

| Risk ID | Threat Ref | Rationale | Accepted By | Date |
|---------|------------|-----------|-------------|------|
| AR-13-01 | T-13-07 | Export file holds `-dp_uitest` seeded fixtures only (no real user data), stays inside the simulator, never uploaded | Plan 13-10 threat model | 2026-12-11 |
| AR-13-02 | T-13-11 | A 20 s bound adds at most 12 s to one test; no unbounded wait or retry | Plan 13-11 threat model | 2026-12-11 |
| AR-13-03 | T-13-15 | Previews use mock data only; no user data in renders | Plan 13-13 threat model | 2026-12-11 |
| AR-13-04 | T-13-SC | No plan in Phase 13 installs a package (npm/pip/cargo/SPM) | Plans 13-01..13-15 threat models | 2026-12-11 |

*Accepted risks do not resurface in future audit runs.*

---

## Security Audit Trail

| Audit Date | Threats Total | Closed | Open | Run By |
|------------|---------------|--------|------|--------|
| 2026-12-11 | 28 | 28 | 0 | gsd-secure-phase (orchestrator, ASVS L1 grep-depth; auditor skipped by short-circuit) |

---

## Sign-Off

- [x] All threats have a disposition (mitigate / accept / transfer)
- [x] Accepted risks documented in Accepted Risks Log
- [x] `threats_open: 0` confirmed
- [x] `status: verified` set in frontmatter

**Approval:** verified 2026-12-11
