# Phase 13: UI-test stabilization - Research

**Researched:** 2026-12-07
**Domain:** XCUITest stability on an iOS 27.2 simulator (triage protocol, shared launch helper, accessibility-audit exemptions, system-UI matching), Xcode 27.2 and Xcode MCP tooling
**Confidence:** MEDIUM (repo facts and tool behaviour are verified by reading and probing; root causes of the red tests are leads, not proven, because research does not run the UI tests)

<user_constraints>
## User Constraints (from CONTEXT.md)

### Locked Decisions

**Test inventory (UIT-01)**
- **D-01:** The phase covers **every known red, flaky or skipped UI test**, not only the literal L3 entry:
  - The L3 audit entry (`.planning/AUDIT-BACKLOG-2026-11-30.md`):
    - `HistoryInteractionUITests` (`test_editCustomNameAndNotes_persist`, `test_editCategoryChange_persists`);
    - `ExportUITests.test_export_dismissWithoutSaving_showsNoFailureAlert`;
    - History calendar audits and Today dark audits;
    - `SettingsAccessibilityAuditUITests` (3 variants, contrast on `none#type=nil`);
    - `AddDrinkTypeListUITests.test_step1_showsSections_andNoRecent_whenNoHistory`;
    - `EditDrinkAccessibilityAuditUITests` dark (Price contrast) and ax5 (Volume clipped).
  - Added from research and STATE:
    - `HistoryUnitDisplayUITests.test_unitSwitch_reRendersSubtitle`;
    - `InsightsUITests.test_heroCard_holdsHeight_…` (red since 2cb2649);
    - known failures DL-T01 to DL-T04 from v1.4.
  - The four folded todos below.
- **D-02:** The first plan starts with an **inventory run**. It runs the audit classes one class per run, with no class containing the skipped D1 methods, and finds the exact red methods behind the unnamed entries ("History calendar and Today dark audits"). The confirmed method list goes into `13-TRIAGE.md` before triage.
- **D-03:** The two `SheetDismissTabSwitchUITests` methods skipped in the scheme (D1 simulator crash) are **in scope**. The owner reports that the Dashboard flash is gone since the UI revamp. Run each method three times, selected by explicit method identifier, never by class selector (PITFALLS L3-d).
  - If all three runs pass without a crash, remove the skip entries from the scheme.
  - If a run still crashes, keep the skip and record the crash evidence in `13-TRIAGE.md`.
  - **Reversibility:** reversible: one scheme entry per method.

**Triage protocol (UIT-01, UIT-02)**
- **D-04:** Run each isolated test through **Xcode MCP `RunSomeTests`, three separate calls**, each with an explicit method identifier.
  - Simulator: iPhone 18 Pro. Check the active run destination before every MCP run.
  - Verify each result in the `.xcresult`.
  - No `xcodebuild -test-iterations` unless MCP lacks a needed capability. If so, name the missing capability, per AGENTS.md "MCP first".
- **D-05:** Record the classification in **`.planning/phases/13-ui-test-stabilization/13-TRIAGE.md`**, one row per test with these columns:
  - test id;
  - the three results;
  - class (deterministic defect / order-dependent / locale-dependent / timing / crash);
  - root cause;
  - action (fix in product / fix in test / narrowed exemption D13-xx / unskip);
  - post-fix results;
  - `.xcresult` reference.
- **D-06:** For an **order-dependent** test (passes in isolation, fails in a larger run), fix the cause. Typical causes are a leaked `@AppStorage` value or `dp_*` defaults, reset at launch. Prove the fix with a single run of the whole affected class.
  - The full suite is still only proposed to the owner, never started by an agent.
- **D-07:** A **timing** test (1 or 2 of 3) passes only at **5 of 5** after the fix.
  - The fix is a condition wait on a stable identifier with a bounded timeout. No `sleep`, no whole-test retry.
  - Deterministic tests confirm at 3 of 3 after the fix.
- **D-08:** If the History edit tests prove a **real app defect** in the edit flow (`EditEventView`), fix it in Phase 13.
  - First add a failing regression test. Then fix the app.
  - Keep the CloudKit and HealthKit forward-compatibility rules and the LWW `touch()` contract.

**Accessibility audit findings (UIT-02, success criterion 3)**
- **D-09:** **Checkpoint per visual defect.** For each visual audit defect (Price contrast in dark mode, Volume clipped at AX5, Settings contrast on `none#type=nil`, and any new one from the inventory):
  1. The executor diagnoses it with Accessibility Inspector or the audit issue element.
  2. The executor consults HIG and the Apple docs through Xcode MCP.
  3. The executor presents 1–2 variants with a preview render.
  4. The owner picks a variant before implementation.
- **D-10:** **Exemption only with evidence.** A narrowed exemption is allowed only when all of the following hold:
  - the element is system-owned or has no identity;
  - Accessibility Inspector or a render proves nothing is actually clipped or unreadable;
  - the scope is one `auditType` plus one element key;
  - each ignored issue is logged as a warning and counted, in the existing D11-28 to D11-31 style;
  - the owner approves it with a decision id **D13-xx**.

  Never blanket-skip and never mute a whole audit type.
- **D-11:** Settle the open items that waited for a device check using **simulator evidence plus owner review**: Accessibility Inspector on the simulator and an AX5 render.
  - Open items: the Settings AX5 picker exemption (D0043-4) and the element-less contrast under D11-31.
  - Ask for a device check only if the simulator evidence is ambiguous.
- **D-12:** If the element-less contrast on Insights and Today dark is localized and fixed at the source, **narrow D11-31 back**. Remove `ignoreTabBarElementlessContrast` from the screens that no longer need it (R17).

**Locale and system UI (UIT-03)**
- **D-13:** **One shared English launch helper** adds `-AppleLanguages (en)` and `-AppleLocale en_US` to every UI test launch.
  - Tests that set their own locale must be able to override it. `OnboardingLocaleDefaultUITests` already passes `-AppleLocale` itself.
  - A **small Polish-locale suite** (a few tests) still checks locale-sensitive output and system UI under `pl_PL`, so locale bugs are not hidden (PITFALLS L3-b).
- **D-14:** UIT-03 is enforced by a **one-time audit, recorded in `13-TRIAGE.md`**. A grep plus a review covers every query on system alerts, sheets, panels and springboard. No permanent guard test. The rule already lives in AGENTS.md.
- **D-15:** **Export save panel.** If the dismiss test proves to be simulator timing, the fix is a longer, bounded condition wait (about 15–20 s) on the same `DOCPicker.filenameTextField` identifier, then the 5 of 5 threshold (D-07). No sleep, no retry.

### Claude's Discretion
- Name and location of the shared launch helper (for example in `drinkpulseUITests/Features/Shell/`), and how existing `launchArguments` call sites move onto it.
- Which tests make up the small Polish-locale suite, as long as they cover number/date output and at least one system UI interaction.
- Plan and wave split, and file splits under 300 lines.
- Exact wait timeouts within D-07 and D-15.

### Folded Todos
- **Stabilize flaky Export dismiss UI test** (`.planning/todos/pending/2026-11-13-export-dismiss-uitest-flaky.md`): the save panel did not present in one full run. It is triaged under D-04 to D-07, with the fix rule D-15.
- **Diagnose failing History edit UI tests** (`.planning/todos/pending/2026-11-13-history-edit-uitests-failing.md`): two tests fail deterministically, with a possible data-integrity defect. Diagnose it with a bisect over the History and Edit files, and apply D-08 if the app is wrong.
- **Localize element-less contrast and History audit findings** (`.planning/todos/pending/2026-11-22-localize-element-less-contrast-and-history-audit-findings.md`): Insights and Today dark element-less contrast, the History calendar `dynamicType`, and the History search AX5 contrast. Covered by D-02, D-09 to D-12.
- **Decide Settings AX5 picker audit exemption** (`.planning/todos/pending/2026-11-22-decide-settings-ax5-picker-audit-exemption.md`): the D0043-4 exemption on the five Preferences picker labels. Decided under D-10 and D-11 with a D13-xx id.

### Deferred Ideas (OUT OF SCOPE)
- **Phase 18 may be unnecessary:** the owner reports the Dashboard flash is gone since the UI revamp. Re-evaluate Phase 18 separately (for example `/gsd-phase`) after confirmation on the device. Phases 14–18 are not changed here.
- **Name secondary ink and add Increase Contrast variants** (`.planning/todos/pending/2026-11-22-name-secondary-ink-and-add-increase-contrast-variants.md`): design-system work, not test stabilization. A D-09 fix may use `dpSecondaryText` without naming it.
- **App-wide locale-aware number formatting** (`.planning/todos/pending/2026-12-06-app-wide-locale-aware-number-formatting.md`): a product feature. The Polish-locale suite (D-13) may expose related bugs. Record them; do not fix them here.
</user_constraints>

<phase_requirements>
## Phase Requirements

| ID | Description | Research Support |
|----|-------------|------------------|
| UIT-01 | Every failing or flaky UI test listed in audit item L3 is run three times in isolation and classified (deterministic defect, order-dependent, locale-dependent or timing) | MCP `RunSomeTests` returns per-call `xcresultBundlePath` and method-level results (verified by probe); three calls per method; triage table seeded with leads in "Known tests and leads"; `xcresulttool get test-results tests/test-details` and `export attachments --only-failures` read failure evidence |
| UIT-02 | Deterministic failures are fixed in the product, or covered by a narrowed exemption with a stated reason approved by the owner; the listed tests pass in isolation | Exemption plug-in points (`exemptSystemControl` closure, `exemptElementKeys`) and their limits; fix-site leads (EditDrink, Settings, Add Drink test seed); D-06/D-07/D-09 thresholds; counted-warning gap in the `exemptSystemControl` branch |
| UIT-03 | UI tests match system UI by identifier or position, never by a localized label | Grep audit already run (inventory below): only the Export save panel is out-of-process system UI and it already matches by identifier and position; shared English launch helper design, calendar and onboarding-unit side effects of `en_US`, Polish-locale suite candidates |
</phase_requirements>

## Summary

Phase 13 is a test-infrastructure and triage phase. No external package is needed. The tools are Xcode 27.2 (build 27B52), XCTest/XCUIAutomation, Xcode MCP and `xcrun xcresulttool` 25407 for reading result bundles. The work splits into five tracks: (1) an inventory plus 3x isolated triage with a `13-TRIAGE.md` ledger; (2) a shared English launch helper migrated over 78 `XCUIApplication()` sites in 74 files, a small Polish-locale suite and the UIT-03 grep audit; (3) functional and test-side fixes (History edit tests, Export dismiss, Add Drink type list, unit display, state leakage); (4) visual audit defects with an owner checkpoint per defect; (5) the D1 harness un-gate and the closing re-runs.

Research found six facts that contradict or sharpen CONTEXT.md and that the planner must act on: the scheme has no skip entries (the D1 tests are gated in code by `DP_RUN_FLASH_HARNESS`); the `InsightsUITests.test_heroCard_holdsHeight_…` test no longer exists (DL-T01 is stale); `AddDrinkTypeListUITests.test_step1_showsSections_andNoRecent_whenNoHistory` is a deterministic test defect (the default seed contains a drink, so Recent is shown); the two History edit tests pass in full runs and fail in class-group runs (order-dependent lead, with a concrete leak candidate: `dp_color_scheme` is never reset); the English helper with `en_US` flips the week start and onboarding unit defaults relative to today's region-DE baseline and breaks four Insights tests that compute weeks with the runner's `Calendar.current`; and the Edit Drink AX5 "Volume clipped" finding is the same system Form-picker family that D11-28 already exempts on Add Drink step 2, through the shared `DrinkServingSection`.

**Primary recommendation:** Run the inventory and the 3x baseline first under the current Polish simulator (so "locale-dependent" is measurable), then land the helper migration as one sequential plan, then fix by class, and keep every Xcode run on MCP `RunSomeTests` with explicit `Class/method()` identifiers, one method per call, verified in the `.xcresult`.

## Architectural Responsibility Map

| Capability | Primary Tier | Secondary Tier | Rationale |
|------------|-------------|----------------|-----------|
| Triage runs and evidence (3x isolated, `.xcresult`) | Xcode MCP (`RunSomeTests`) | `xcrun xcresulttool` (read-only) | D-04; MCP returns method-level state plus `xcresultBundlePath` |
| English/Polish launch locale | UI test target (new helper in `drinkpulseUITests/Features/Shell/`) | App (`-AppleLanguages`/`-AppleLocale` read by the system defaults, argument domain) | Test-only concern; no app code change |
| State reset between tests (`dp_*` defaults) | App test seam (`UITestSeed.resetTransientDefaults()`, DEBUG, `isActive` guarded) | UI test launch arguments | The app owns its defaults; a launch argument would override UI writes made inside a test |
| Audit exemptions (D13-xx) | UI test target (`AccessibilityAuditSupport` and per-feature exemption enums) | Owner decision log (STATE.md) | Exemption lives in test code, decision id lives in project records |
| Visual audit defect fixes (Price contrast, AX5 Volume, Settings) | Product UI (SwiftUI views, `DesignSystem`) | Owner checkpoint (D-09) | Success criterion 3: fix the product, do not mute the test |
| System UI interaction (save panel, alerts) | UI test target (identifier or position queries) | none | UIT-03 |
| D1 harness gate | UI test source (`skipUnlessFlashHarnessEnabled`) | Scheme (only if an env var is used temporarily) | Gate is in code, not in the scheme (verified) |

## Standard Stack

### Core
| Tool | Version | Purpose | Why Standard |
|------|---------|---------|--------------|
| Xcode / XCTest / XCUIAutomation | Xcode 27.2, build 27B52 `[VERIFIED: xcodebuild -version]` | UI tests, `performAccessibilityAudit`, `XCUIAccessibilityAuditIssue` | Project stack; AGENTS.md says UI tests are XCUITest |
| Xcode MCP `RunSomeTests`, `GetTestList`, `XcodeListRunDestinations`, `XcodeSwitchRunDestination` | current session | Isolated test runs, destination check | AGENTS.md "MCP first"; D-04 |
| `xcrun xcresulttool` | 25407, schema 0.5.0 `[VERIFIED: xcrun xcresulttool version]` | Read counts, device name, per-test details and failure attachments from a result bundle | AGENTS.md D-04 "verify each result in the `.xcresult`"; Phase 11 precedent |

### Supporting
| Tool | Version | Purpose | When to Use |
|------|---------|---------|-------------|
| `xcrun simctl spawn <udid> defaults read -g …` | system | Read the simulator system locale | Once, to record the baseline locale in `13-TRIAGE.md` |
| Accessibility Inspector (simulator) | Xcode 27.2 | Diagnose element-less contrast and clipping | D-09 / D-11 diagnosis before any fix or exemption |

### Alternatives Considered
| Instead of | Could Use | Tradeoff |
|------------|-----------|----------|
| 3 MCP calls per test | `xcodebuild -test-iterations 3 -test-repetition-relaunch-enabled YES` | One process per repetition, fewer calls. **MCP gap:** `RunSomeTests` has no repeat-count or retry parameter (its schema has only `tests` and `workspaceIdentifier`). Using the CLI needs explicit owner approval; the agent must not self-approve it (owner memory note, 2026-11-14). Recommended: accept the extra MCP calls. |
| Calling `RunSomeTests` with a method list | One method per call | A multi-method call runs the methods in one session, so it cannot prove "passes in isolation". One method per call is required for the classification. |

**Installation:** none. **Package Legitimacy Audit:** not applicable, this phase installs no external package (`npm`/`pip`/`cargo` ecosystems are not involved).

## Architecture Patterns

### System Architecture Diagram

```
 Inventory (D-02)                     Triage (D-04..D-07)                      Fix tracks
 ───────────────                      ───────────────────                      ──────────
 GetTestList (ids) ──┐                                                    ┌─> test-side fix (seed, wait, leak reset)
 class-by-class      ├─> red method ─> RunSomeTests x3, one id per call ─>├─> product fix (D-09 owner checkpoint)
 audit runs          │   list          (active dest = iPhone 18 Pro)      ├─> narrowed exemption D13-xx (D-10)
 D1 methods by id ───┘   13-TRIAGE.md   │                                 └─> unskip / keep gate (D-03)
                                         v
                              xcresultBundlePath (returned by MCP)
                              xcresulttool get test-results summary  -> result, deviceName
                              xcresulttool get test-results test-details --test-id
                              xcresulttool export attachments --only-failures  -> failure screenshot
                                         |
                                         v
        Shared English launch helper (new)  ──>  78 XCUIApplication() sites, 74 files
              |                         \
              | -AppleLanguages (en)     \__ Polish-locale suite (pl_PL) incl. Export save panel
              | -AppleLocale en_US
              v
        app process: Locale/Calendar from en_US (week start, 12h clock, onboarding units)
        runner process: still pl_DE (Calendar.current) -> mismatch in 4 Insights tests
```

### Recommended Project Structure
```
drinkpulseUITests/Features/Shell/
├── UITestLaunch.swift            # new: XCUIApplication factory + locale pair (replace semantics)
├── UITestCalendar.swift          # new (or inside UITestLaunch): the calendar the app runs under
├── AccessibilityAuditSupport.swift   # 287 lines: split before adding anything (300 ceiling)
drinkpulseUITests/Features/Shell/PolishLocaleUITests.swift   # new small suite (discretion)
.planning/phases/13-ui-test-stabilization/13-TRIAGE.md       # ledger (D-05)
```

### Pattern 1: Shared English launch helper (D-13)
**What:** One factory returns an `XCUIApplication` that already carries `-AppleLanguages (en)` and `-AppleLocale en_US`. Existing `app.launchArguments += [...]` lines stay untouched, so migration is a one-token substitution per site. Override replaces the existing pair instead of appending a second one.
**When to use:** every UI test launch, including `AuditLaunch.arguments` users, relaunch sites (`WeeklySummaryTapUITests` creates two apps), and `OnboardingLocaleDefaultUITests`.
**Why replace, not append:** how the argument domain resolves a duplicated `-AppleLocale` key is not documented in what was consulted `[ASSUMED]`; the official note says the argument domain overrides most other domains `[CITED: developer.apple.com/documentation/foundation/userdefaults/argumentdomain]`. Replace semantics avoid depending on it.
**Example:**
```swift
// New file: drinkpulseUITests/Features/Shell/UITestLaunch.swift
import XCTest

/// The language and region a UI test launches the app under (UIT-03, D-13).
struct UITestLocale {
    let languages: String   // argv form, e.g. "(en)"
    let region: String      // e.g. "en_US"

    static let english = UITestLocale(languages: "(en)", region: "en_US")
    static let polish = UITestLocale(languages: "(pl)", region: "pl_PL")
}

extension XCUIApplication {
    /// Replaces the old `XCUIApplication()` call. Use `locale:` for a test that needs another one.
    @MainActor
    static func dpLaunchApp(locale: UITestLocale = .english) -> XCUIApplication {
        let app = XCUIApplication()
        app.dpSetLocale(locale)
        return app
    }

    @MainActor
    func dpSetLocale(_ locale: UITestLocale) {
        var arguments = launchArguments
        for key in ["-AppleLanguages", "-AppleLocale"] {
            if let index = arguments.firstIndex(of: key), arguments.indices.contains(index + 1) {
                arguments.removeSubrange(index...(index + 1))
            }
        }
        launchArguments = arguments + ["-AppleLanguages", locale.languages, "-AppleLocale", locale.region]
    }
}
```
`launchArguments` and `launch()` semantics are documented: arguments set before `launch()` apply to that launch, changes after launch apply to the next one, and `activate()` re-supplies the original launch arguments `[CITED: XCUIApplication launchArguments / activate(), Xcode MCP DocumentationSearch]`. The existing form `"-AppleLocale", locale, "-AppleLanguages", "(en)"` in `OnboardingLocaleDefaultUITests.swift:29-30` is the working precedent for the argv shape `[VERIFIED: file read]`.

### Pattern 2: Triage call (D-04)
**What:** one `RunSomeTests` call per method, identifier format `Class/method()` (the `GetTestList` format), target `drinkpulseUITests`.
```json
{"workspaceIdentifier": "<from XcodeListWorkspaces>",
 "tests": [{"targetName": "drinkpulseUITests",
            "testIdentifier": "AddDrinkTypeListUITests/test_step1_showsSections_andNoRecent_whenNoHistory()"}]}
```
The probe call (a unit test, `AlcoholCalculationTests/beerHalfLitre5Percent()`) returned `counts`, per-test `state` and `errorMessages`, `fullSummaryPath`, `fullConsoleLogsPath` and `xcresultBundlePath` `[VERIFIED: probe call 2026-12-07]`. The result bundle opened with `xcresulttool get test-results summary` and reported `deviceName: iPhone 18 Pro`, `osVersion: 27.2`, `platform: iOS Simulator`, `result: Passed` `[VERIFIED: probe]`.
**Rules:** call `XcodeListRunDestinations` first and switch with `XcodeSwitchRunDestination` if the active destination is not "iPhone 18 Pro" (owner memory note: a run on the physical device was reported as passed once). Trust the bundle's `deviceName` and `result`, not the MCP count. The MCP result path is a temp directory; copy the summary numbers and the bundle's `deviceName` into `13-TRIAGE.md` and keep any bundle you need under the git-ignored `build/` (`.gitignore` lists `build/` and `*.xcresult`) `[VERIFIED: .gitignore lines 54-55]`.

### Pattern 3: Condition wait, no sleep (D-07, D-15)
Use `waitForExistence(timeout:)` / `waitForNonExistence(timeout:)` and always assert the returned `Bool`, with one bounded timeout per wait. Do not add `Thread.sleep`/`usleep` and do not wrap a test in a retry. (Existing `Thread.sleep(forTimeInterval: 10)` in `DuplicateEditPersistenceUITests` is an intentional autosave-window regression and is out of scope.)

### Pattern 4: Where a D13-xx exemption plugs in
`assertNoAuditIssues` in `AccessibilityAuditSupport.swift` has these opt-ins `[VERIFIED: file read]`:
- `exemptElementKeys: Set<String>`: applies to `dynamicType` and `textClipped` only; one attachment with the count.
- `exemptSystemControl: ((XCUIAccessibilityAuditIssue) -> String?)?`: any audit type; the closure returns the reason; each hit becomes one warning-severity issue. **It is not counted.** D-10 requires "logged as a warning and counted", so a D13-xx exemption that goes through this closure needs a per-variant count attachment added (the D11-29/30/31 branches already have counters). Existing closures to copy: `HistoryAuditSystemControls.exemption`, `AuditSearchField.exemption`, `OnboardingAuditExemptions.glassPrimaryButton`.
- `ignoreTabBarElementlessContrast` (D11-31): contrast with `issue.element == nil` while the real tab bar exists.
`AccessibilityAuditSupport.swift` is 287 lines; adding a counter pushes it over the 300 ceiling. Split `AccessibilityAuditKey` and `AuditLaunch` (or the exemption branches) into their own files in the same task.
Audit issue properties are documented: `auditType`, `compactDescription`, `detailedDescription`, `element` (optional) `[CITED: /documentation/XCUIAutomation/XCUIAccessibilityAuditIssue, Xcode MCP DocumentationSearch]`. The `performAccessibilityAudit` method page itself is not in the MCP documentation index (same gap STACK.md recorded); the call signature used here is the in-repo, compiling one.

### Anti-Patterns to Avoid
- **Blanket `-dp_color_scheme system` in the helper:** the app reads that key from the argument domain, which overrides stored values, so `SettingsUITests` appearance toggling would stop working. Reset the key at launch in the app test seam instead (see Pitfall 4). The audit classes already pass it deliberately.
- **Running a class selector that contains the D1 methods:** crashes the runner (PITFALLS L3-d). Use explicit ids.
- **Whole-test retry or `-retry-tests-on-failure` as a fix:** hides defects (STACK.md "What NOT to add").
- **Matching `.sheets`/`.dialogs` by a system-localized label:** see UIT-03 audit.

## Don't Hand-Roll

| Problem | Don't Build | Use Instead | Why |
|---------|-------------|-------------|-----|
| Repeating a test N times | A loop inside a test or a retry wrapper | N separate MCP calls (D-04) | Each call is a fresh app process and a fresh `.xcresult`; a loop shares state |
| Reading a failure | Parsing MCP console text | `xcresulttool get test-results test-details --test-id` and `export attachments --only-failures` | Official result-bundle readers (help text verified) |
| Audit exemption | A new ad hoc `if` in a test | The existing opt-ins and closures in `AccessibilityAuditSupport` | Keeps the D11-28..31 logging/count contract and the "one auditType plus one key" scope |
| Waiting for the save panel | `sleep` | `waitForExistence` on `DOCPicker.filenameTextField` | D-15 |
| Locale override | Appending a second `-AppleLocale` pair | Replace the pair in the helper | Avoids an undocumented duplicate-key rule |

**Key insight:** every "flaky" label in L3 was set before anyone read the failure artifacts. The `.xcresult` failure screenshot and the audit issue description answer most of the open questions faster than reasoning about timing.

## Known tests and leads (seed for `13-TRIAGE.md`)

Status of each CONTEXT D-01 item as found in source this session. Classifications are leads, not conclusions.

| Test | What research found | Lead / likely class |
|------|--------------------|---------------------|
| `InsightsUITests.test_heroCard_holdsHeight_whenSwitchingToAllTimeScope` (DL-T01) | **No longer exists.** `grep holdsHeight` over `drinkpulseUITests` finds nothing; `GetTestList` lists 7 `InsightsUITests` methods and none is this one; `git log -S holdsHeight` shows the removal inside `2370b520` (plan 0046). `[VERIFIED: grep, GetTestList, git log]` | Triage row = "removed in plan 0046"; ask the owner to confirm DL-T01 is closed (CONTEXT lists it in D-01) |
| `AddDrinkTypeListUITests.test_step1_showsSections_andNoRecent_whenNoHistory` | `launch()` passes no `-dp_uitest_dataset`, and `UITestSeed.seedFixtures` then inserts one 500 ml beer dated `.now` (`UITestSeed.swift` lines ~170-182: `consumptionDate: .now, volumeMl: 500, abv: 0.05 … category: .beer`). `DrinkTypeListView` builds Recent from all events (`recentDescriptor`, `RecentDrinks.make`), so the Recent header exists and the test's `XCTAssertFalse(sectionHeader("recent").exists)` cannot pass. `[VERIFIED: file reads]` | **Deterministic test defect.** Fix in test: launch with `-dp_uitest_dataset empty` (`UITestSeed.seedEmptyFixture`, matches `"empty"`, profile only). Other tests in the class rely on the seeded beer and stay as they are |
| `HistoryInteractionUITests.test_editCustomNameAndNotes_persist` / `test_editCategoryChange_persists` (DL-T02, DL-T03) | Failed in scoped class-group run G3 (plan 11-04) and in the plan 09-08 scoped gate; **passed in the plan 11-05 full run and the plan 11-23 final full run** (`11-EVIDENCE.md`: "The two History edit tests passed in the full run and failed in the scoped G3 run with the same code state"). The todo's "deterministic" wording is therefore not established. Both fail at the step after tapping `drinkForm.confirm` (row not found within 5 s). `EditVolumeIntegrityUITests` (no-op save) and `DuplicateEditPersistenceUITests` pass. `[VERIFIED: 11-EVIDENCE.md lines 152-153, todo, file reads]` | **Order-dependent lead** (D-06). Steps: 3x isolated; then the whole class once; read the failure screenshot with `export attachments --only-failures`; compare which earlier class methods run first (`test_contextMenu*`, alphabetical order). `save()` in `EditEventView+Actions.swift` writes every field, calls `event.touch()`, `HealthWriteHooks.update`, then `navigation.pop()`; no defect is visible by reading. A real app defect (D-08) stays open until the isolated runs say otherwise. The `confirm` tap has no `waitForExistence` first (other edit tests wait 3 s) |
| `ExportUITests.test_export_dismissWithoutSaving_showsNoFailureAlert` (DL-T04) | Failure was only the first assertion (`ExportUITests.swift:47`, panel did not present within 8 s); it passed in later runs. The test dismisses with `app.swipeDown(velocity: .fast)` on the app. `[VERIFIED: file read, todo]` | **Timing lead.** Fix per D-15: bounded wait (15-20 s) on `DOCPicker.filenameTextField`, 5 of 5. Optional hardening to check in the same task: dismiss the panel with the picker nav bar's leftmost button by position (mirrors the existing last-button Save) instead of a fast swipe `[ASSUMED]` |
| `HistoryUnitDisplayUITests.test_unitSwitch_reRendersSubtitle` | Only needs isolated runs; no cause visible. Uses app-owned English strings and a predicate on `label CONTAINS 'Millilitres' OR 'fl oz'` | Unknown, inventory decides |
| `SettingsAccessibilityAuditUITests` x3 | Ungated class; passes only `ignoreTabBarOccludedContent: true`; the other classes that see an element-less `contrast` (History, Insights, Today over limit) additionally opt into `ignoreTabBarElementlessContrast`. Open question recorded 2026-11-20 said this class "passes without" the picker exemption; L3 (2026-12-05) says all 3 variants now fail with `contrast` on `none#type=nil`, and also fail at `dbec0ecd`. `[VERIFIED: file reads, open-questions.md]` | D11-31 family (element-less contrast). D-09/D-12 path: localize first (swap one control at a time as plan 0048 did for onboarding); an exemption only with D-10 evidence |
| `EditDrinkAccessibilityAuditUITests` ax5 (Volume clipped) | `EditEventView` renders `DrinkServingSection`, whose doc comment says "shared by Add Drink step 2 and Edit Drink". At AX5 its three pickers become `.navigationLink` rows. Add Drink step 2 AX5 already carries the owner decision D11-28: `exemptElementKeys: ["Volume", "Strength", "Amount", "none#type=nil"]`; the Edit Drink AX5 audit passes **no** exemption. `[VERIFIED: file reads]` | Same system Form-control family as D11-28, now on a second screen. Options for the D-09 checkpoint: (a) owner extends the D11-28 scope to Edit Drink as D13-xx after Accessibility Inspector/AX5 render evidence, or (b) change the AX layout. Do not copy the exemption silently |
| `EditDrinkAccessibilityAuditUITests` dark (Price contrast) | `PriceCurrencySection` uses a plain `TextField(String(localized: "addDrink.pricePlaceholder"), text:)`, so the placeholder uses the system placeholder style on `brandRowBackground`. Lead only `[ASSUMED]`. `TextField(_:text:prompt:)` exists and takes a `Text` prompt `[CITED: /documentation/SwiftUI/TextField/init(_:text:prompt:)-4kzyv]`; `Color.dpSecondaryText` (4.96:1) is the project's contrast-safe ink | D-09 checkpoint with a preview render in dark; read the audit issue element first to confirm it is the placeholder |
| History calendar audits | `HistoryAuditSystemControls.exemption(calendar: true)` exempts `dynamicType` only for elements inside the `history.calendar` frame. open-questions.md: the red `test_historyCalendar_standard_hasNoAuditIssues` finding is `dynamicType` on the calendar mode's own day header and row texts, i.e. outside the calendar frame, same texts pass in list mode. `test_historySearch_active_ax5_hasNoAuditIssues`: `contrast` on "Check the spelling or try a new search." (suspected keyboard overlap). `[VERIFIED: file reads, open-questions.md]` | Inventory run confirms which methods are red now; D-09 diagnosis |
| Today dark audits | `DashboardAccessibilityAuditUITests.test_home_dark_…` opts into `ignoreTabBarOccludedContent` only; `DashboardOverLimitAccessibilityAuditUITests` also opts into `ignoreTabBarElementlessContrast`. open-questions: element-less contrast on Today dark over limit (1) | Inventory run decides which are red; D-12 narrowing applies to screens where the cause is found |
| `SheetDismissTabSwitchUITests` (2 gated methods, DL-T05/T06) | **The scheme has no skip entries.** `drinkpulse.xcscheme` has no `SkippedTests` node (read in full). Commit `7631c4da` replaced the scheme skip with a code guard `skipUnlessFlashHarnessEnabled()` (`DP_RUN_FLASH_HARNESS == "1"`) in `test_sheetCancelThenTabSwitch_cycle_staysNavigable_recordsFrameDeltas` and `test_sheetCancelThenTabSwitch_emptyStore_recordsFrameDeltas`. The third method `test_tabSwitchWithoutSheet_control_recordsFrameDeltas` is not gated. `[VERIFIED: scheme read, file read, git log]` | D-03 "remove the skip entries from the scheme" means: remove the two `try skipUnlessFlashHarnessEnabled()` calls and the helper, and fix the doc comments. To run them for triage without editing the scheme, remove the guard in the working tree first (a `DP_RUN_FLASH_HARNESS=1` scheme variable is the alternative, with Phase 11's add-then-remove precedent) |
| `HistoryInteractionUITests.test_segmentSwitch_alternatingDirection_endsInCorrectState` (DL-T07) | Watched flake, not in CONTEXT D-01 | Optional: add to the inventory as a 3x watch row |
| Gated `AccessibilityAuditUITests` (16 methods) | Skipped unless `DP_RUN_A11Y_AUDIT=1` (D11-26); Phase 11 recorded 16 of 16 passing after fixes. `[VERIFIED: file read, 11-EVIDENCE]` | Not part of the default red list. Run it once with the variable only if an owner decision wants confirmation |

## Common Pitfalls

### Pitfall 1: `en_US` is not a neutral locale for this app
**What goes wrong:** The app derives week intervals from `Calendar.current` (`calendar.firstWeekday`, `dateInterval(of: .weekOfYear…)`, `DashboardViewModel.swift:79`, `InsightsPeriod.swift`, `InsightsViewModel+Charts.swift:34`). The simulator baseline is region DE (`AppleLocale pl_DE`, languages `pl-DE, en-DE, de-DE` `[VERIFIED: simctl spawn defaults read]`), so weeks start on Monday today. Under `-AppleLocale en_US` the app's week starts on Sunday, while the test runner process keeps `pl_DE`. Four tests compute week values with the runner's `Calendar.current`: `InsightsAccessibilityAuditUITests.elapsedDaysInCurrentWeek()`, `InsightsChartAccessibilityUITests.expectedElapsedSlots("Week")`, and the month/streak helpers in `InsightsStreakUITests` and `InsightsDrinkFreeDaysUITests` `[VERIFIED: grep]`.
**Also changes:** onboarding unit defaults (`OnboardingViewModel.unitSystem(for:)` switches on `locale.measurementSystem`: US gives `.usCustomary`, so tests that complete real onboarding without `-dp_uitest_unit` now default to US units; only `OnboardingLocaleDefaultUITests` asserts units today), 12-hour clock in `EventRowStrings` (`formatted(.dateTime.hour().minute())`; no test asserts a clock string today `[VERIFIED: grep AM/PM]`).
**Not changed:** decimal formatting asserted by tests ("2.0 std", "16.9 fl oz") already uses a dot under the current comma-decimal region, so the app formats these independent of locale `[VERIFIED: tests pass in full runs under pl_DE]`.
**How to avoid:** give the runner an explicit calendar for the app's locale (`var c = Calendar(identifier: .gregorian); c.locale = Locale(identifier: "en_US")`) in a shared test helper and use it in those four files; run `DashboardUITests`, `DashboardPercentRuleUITests` and all `Insights*` classes after the migration; run the onboarding classes. The owner could instead choose `en_DE` (English, region DE) to keep exact parity with the passing baseline; D-13 says `en_US`, so keep it unless the owner changes it (Open Question 1).
**Warning signs:** a week-scoped Insights/Dashboard assertion off by one on Mondays and Sundays only.

### Pitfall 2: Wrong simulator destination reported as green
**What goes wrong:** MCP `RunSomeTests` runs on Xcode's active destination; a run on a physical device once reported "908 passed" falsely (owner memory note, 2026-12-03). Also, after deletions or renames the MCP list can show stale tests as Passed (open-questions, plan 0046).
**How to avoid:** `XcodeListRunDestinations` before every run (currently active: "iPhone 18 Pro", 27.2, `[VERIFIED]`); read `deviceName`, `result` and the test list from the `.xcresult`; rebuild-clean if a stale id appears. Never run on "iPhone" or "iPhone Dawid".

### Pitfall 3: Running a class that contains the D1 methods
**What goes wrong:** the sheet-mode methods crash the runner on the iOS 27 simulator (D1). A class selector for `SheetDismissTabSwitchUITests` includes them once the guard is removed.
**How to avoid:** explicit method ids for those two methods; keep the guard until three clean explicit runs exist. The control test is safe and ungated.

### Pitfall 4: Leaked `dp_*` defaults between tests
**What goes wrong:** `UITestSeed.resetTransientDefaults()` clears only `reminderEnabled`, `healthWriteEnabled`, `weeklySummaryEnabled`, `pendingOpenInsights` and the Health sample count `[VERIFIED: UITestSeed.swift:81-88]`. It does not clear `dp_color_scheme`, `dp_reminder_hour`, `dp_reminder_minute` or `dp_pending_add_drink` (`AppStorageKeys.swift`). `SettingsUITests` toggles the stored appearance to Light or Dark (`startLabel.contains("Dark") ? "Light" : "Dark"`) and never restores it, so every later class that launches without `-dp_color_scheme system` inherits a forced scheme, and that same test itself depends on the previous stored value. The audit classes already defend with `-dp_color_scheme system`; other classes do not. XCUITest relaunches but does not reinstall, so app-domain defaults persist across tests.
**How to avoid:** extend `resetTransientDefaults()` (DEBUG, behind `isActive`, called from `drinkpulseApp.swift:27`) with `colorScheme`, `reminderHour`, `reminderMinute`, `pendingAddDrink`. Prove with one run of the affected class (D-06). Keep it inside the `#if DEBUG` block; the Release stub is an empty function.

### Pitfall 5: Simulator-global appearance
**What goes wrong:** audit tests set `XCUIDevice.shared.appearance`, which is simulator-global; a crash mid-test can leave it dark. `pinAppearance` registers a restore in a teardown block, and restores `.light` when the previous value was `.unspecified` (the simulator rejects `.unspecified`).
**How to avoid:** keep using `pinAppearance`; in triage, read the appearance before a run if results look inverted.

### Pitfall 6: Audit results depend on the date
**What goes wrong:** the `multiday` fixture is relative to `.now`, so weekday-dependent content (week bars, over-limit states) changes between days. Today is Monday 2026-12-07.
**How to avoid:** record the run date and weekday in each `13-TRIAGE.md` row; a failure that appears on one weekday only is "order/state", not "timing".

### Pitfall 7: Files near the 300-line ceiling
`AccessibilityAuditSupport.swift` 287, `SettingsUITests.swift` 263, `AddDrinkFlowUITests.swift` 260, `HealthWriteHooksUITests.swift` 259, `HistoryInteractionUITests.swift` 252 `[VERIFIED: wc -l]`. The helper migration does not add lines; the exemption counter and any new test do. Run the AGENTS.md `find … awk '$1 > 300'` check at the end of every plan.

## Code Examples

### Read a result bundle (after any MCP run)
```bash
R="<xcresultBundlePath returned by RunSomeTests>"
xcrun xcresulttool get test-results summary --path "$R"          # result, counts, devicesAndConfigurations[].device.deviceName
xcrun xcresulttool get test-results tests --path "$R"            # per-test results (use this, not MCP counts)
xcrun xcresulttool get test-results test-details --path "$R" --test-id "HistoryInteractionUITests/test_editCategoryChange_persists()"
xcrun xcresulttool export attachments --path "$R" --output-path "$PWD/build/p13-attach-<id>" --only-failures
```
All four subcommands were confirmed with `--help` on xcresulttool 25407 `[VERIFIED: tool help]`. `summary` was run on a real bundle and returned `result`, test counts and the device block `[VERIFIED: probe]`. These are read-only tools on an existing bundle, not a build or test run.

### Triage ledger row (D-05)
```markdown
| test id | run 1 | run 2 | run 3 | class | root cause | action | post-fix | xcresult ref |
| AddDrinkTypeListUITests/test_step1_showsSections_andNoRecent_whenNoHistory() | fail | fail | fail | deterministic defect (test) | default seed has a beer, Recent is shown | fix in test: -dp_uitest_dataset empty | 3/3 pass | deviceName iPhone 18 Pro, result Passed, <date> |
```

### Counted exemption (shape only, add to the `exemptSystemControl` branch)
```swift
// Inside assertNoAuditIssues, next to the other counters:
var systemControlIgnored = 0
// in the exemptSystemControl branch: systemControlIgnored += 1 (the warning is already recorded)
// after the audit: add an attachment "D13-xx exempted: <count> screen=… variant=…", also when 0
```

## UIT-03 audit (inventory already run, to be re-confirmed in `13-TRIAGE.md`)

Grep over `drinkpulseUITests` for `springboard`, `com.apple.`, `addUIInterruptionMonitor`, `activityViewController`, share-sheet and `UIActivity` terms returned **no matches** `[VERIFIED: grep]`. Remaining system-UI touchpoints:

| Site | Query | Verdict |
|------|-------|---------|
| `ExportUITests` save panel (out-of-process document picker) | `app.textFields["DOCPicker.filenameTextField"]` (identifier); `app.navigationBars["FullDocumentManagerViewControllerNavigationBar"]` (identifier); Save is the **last** nav-bar button by position (`buttons.element(boundBy: count - 1)`); replace-confirmation alert via `app.alerts.firstMatch` and `buttons.element(boundBy: 0)` (position) | Compliant. Keep; the Polish suite should drive this flow under `pl_PL` |
| App alerts (`Delete All Data?`, `Export complete`, `Export Failed`, `Import Failed`, `Some Health Data Remains`, `Couldn't Delete All Data`, OK/Cancel buttons) | `app.alerts["<English app title>"]`, `buttons["OK"]`, `buttons["Cancel"]` | App-owned strings from `String(localized:)`, English only. Allowed by CONTEXT. `DataSection.swift`/`DeleteAllDataSection.swift` supply the titles and button labels `[VERIFIED: grep]` |
| Add Drink toolbar Cancel | `navigationBars["Add Drink"].buttons["Cancel"]` (about 8 sites); the control is `Button(role: .cancel) { dismissSheet() }` with no title (`DrinkTypeListView.swift:82`) so the label is **system-provided** | Matches by label. It is in-process UI and passes under the Polish simulator in full runs (`ShellNavigationUITests`, 0 failures in G1), so the in-process label resolves to English; the mechanism is `[ASSUMED]`. Re-confirm in the Polish suite (one Add Drink cancel) and note it in the audit; the safer match is the toolbar button by position or an identifier if the audit finds a Polish label |
| `ShellNavigationUITests` VoiceOver test | `utterances.contains { $0.localizedCaseInsensitiveContains("Cancel") }` on spoken output | A label match on speech, not a UI query. Spoken text follows the control's label; re-confirm in the inventory run |
| Context-menu items `Log Again`, `Delete`; `Done` buttons (onboarding, Developer menu) | `app.buttons["Log Again"]`, `["Delete"]`, `["Done"]` | App-supplied labels. Compliant |
| Date picker and calendar | `DatePicker.PreviousMonth` identifier; calendar cells matched by day number (comment in `HistoryInteractionUITests+Helpers.swift`: "Matched by the number, never by the system-formatted label") | Compliant |
| Keyboard | `app.keyboards.firstMatch` existence only | Compliant |

Result to record: no query matches out-of-process system UI by a localized label; one in-process system-provided label (`Cancel`) is the single item to re-confirm.

## Polish-locale suite (discretion, D-13)

Run under explicit `-AppleLanguages (pl)` and `-AppleLocale pl_PL` through the helper's `locale: .polish`, so the suite does not depend on the machine's current simulator locale (which is `pl_DE`, not `pl_PL`).
Suggested members (3-5 tests, short): (1) the Export save-panel round trip (system UI under Polish: identifier plus position, already written); (2) a History row/day-header check for date and time output (e.g. today header `label BEGINSWITH "Today"` plus a row's time text exists, locale-sensitive output); (3) the History calendar today cell by day number; (4) `OnboardingLocaleDefaultUITests`-style default unit under `pl_PL` (expects millilitres); (5) optionally the Add Drink Cancel button (the in-process system label above). Number output: the app formats these values with a dot regardless of locale, so a number assertion in the suite would record the deferred "app-wide locale-aware number formatting" todo, not fix it. Record any such finding in `13-TRIAGE.md` as a deferred observation.

## State of the Art

| Old approach | Current approach | When changed | Impact |
|--------------|------------------|--------------|--------|
| D1 tests skipped in the scheme | Skipped by a code guard on `DP_RUN_FLASH_HARNESS` | commit `7631c4da` | D-03 edits test source, not the scheme |
| Audit class gated by env var | Per-screen audit classes run ungated; one 16-method class stays gated by `DP_RUN_A11Y_AUDIT` | Phase 11, D11-22/D11-26 | The red audits are in the ungated classes, so they run in every UI run |
| `xcresulttool get object` | `get test-results …`, `export attachments` | Xcode 27 (tool 25407 marks `object` deprecated) | Use the new subcommands `[VERIFIED: tool help]` |

**Deprecated/outdated:** `xcresulttool get object` and `export object`.

## Assumptions Log

| # | Claim | Section | Risk if Wrong |
|---|-------|---------|---------------|
| A1 | A duplicated `-AppleLocale` argv pair resolves in an undocumented order, so the helper replaces the pair | Pattern 1 | Low: replace semantics are safe either way |
| A2 | Dismissing the Export panel with the nav bar's leftmost button by position is more deterministic than `swipeDown` | Known tests (Export) | Low: optional; D-15 timing fix stands alone |
| A3 | The Price contrast finding is on the placeholder text | Known tests (EditDrink dark) | Medium: wrong element would send the fix to the wrong view; the D-09 diagnosis reads the audit element first |
| A4 | In-process system-provided labels (Add Drink `Cancel`) resolve to English under a Polish simulator because the app bundle is English only | UIT-03 audit | Low-Medium: if wrong, about 8 tests match a Polish label under `pl`; the Polish suite and the helper (English app language) cover it |
| A5 | The History edit tests' order dependence comes from leaked simulator or app state, not an app defect | Known tests (History edit) | Medium: if an app defect exists it needs the D-08 failing-test-first path |
| A6 | `en_US` in the app gives `Calendar.firstWeekday == 1` (Sunday) | Pitfall 1 | Low: the explicit-calendar helper reads the same locale the app gets |
| A7 | Audit issue descriptions become English under the English helper, which would make the Accessibility Inspector and `detailedDescription` easier to read | Pattern 4 | Low: nice to have only |

## Open Questions (RESOLVED)

1. **`en_US` versus `en_DE` for the English helper**
   - What we know: D-13 fixes `en_US`. The passing baseline runs under region DE (Monday week start, 24-hour clock, metric onboarding default). `en_US` changes all three.
   - What's unclear: whether the owner accepts the side effects (calendar helper for four tests, US onboarding defaults) or prefers `en_DE` for parity.
   - Recommendation: keep `en_US` as locked, add the explicit calendar helper, and ask the owner once at the first checkpoint whether parity matters more.
   - **RESOLVED (2026-12-07):** owner chose `en_US` with an explicit calendar helper — CONTEXT D-16.
2. **D-03 threshold for the intermittent D1 crash**
   - What we know: the crash was intermittent in private Liquid Glass code; D-03 asks for 3 clean runs per method.
   - What's unclear: three clean runs do not prove an intermittent crash is gone, and an un-gated crasher would make the default suite untrustworthy.
   - Recommendation: ask the owner whether to use the D-07 bar (5 of 5) for the two D1 methods, and note that keeping the gate is always reversible.
   - **RESOLVED (2026-12-07):** owner chose 5 of 5 for both D1 methods — CONTEXT D-17.
3. **DL-T01 closure**
   - What we know: the test is gone from source since plan 0046.
   - Recommendation: record "removed in 2370b520" in the triage and ask the owner to close DL-T01 and the stale mention in D-01.
   - **RESOLVED (2026-12-07):** owner closed DL-T01 — CONTEXT D-18.
4. **Where the exemption counter lives for `exemptSystemControl`**
   - Recommendation: extend `assertNoAuditIssues` with a per-variant count attachment, split `AccessibilityAuditSupport.swift` in the same task.
   - **RESOLVED (2026-12-07):** implementation detail within Claude's discretion (CONTEXT § Claude's Discretion: file splits); adopted as recommended — the counter lives in `assertNoAuditIssues` after the split. Each exemption it counts still needs an owner-approved D13-xx id (D-10).

## Environment Availability

| Dependency | Required By | Available | Version | Fallback |
|------------|------------|-----------|---------|----------|
| Xcode with project open | All runs | yes | 27.2 (27B52); `XcodeListWorkspaces` returned `drinkpulse.xcodeproj` | Ask the owner to open the project (AGENTS.md); no CLI fallback without approval |
| Xcode MCP `RunSomeTests`, `GetTestList` | D-04 | yes | probe call succeeded | None needed |
| iPhone 18 Pro simulator, iOS 27.2 | Triage runs | yes, booted and active | `deviceName iPhone 18 Pro`, 27.2 | `XcodeSwitchRunDestination` |
| `xcrun xcresulttool` | Evidence | yes | 25407 | none needed |
| Accessibility Inspector | D-09/D-11 diagnosis | not probed (GUI app of Xcode) | Xcode 27.2 | Audit issue `detailedDescription` and failure screenshots |
| Simulator system locale | Baseline record | yes | `AppleLocale pl_DE`, `AppleLanguages pl-DE, en-DE, de-DE` | n/a |

**Missing dependencies with no fallback:** none.
**MCP gap to name (AGENTS.md):** no repeat-count or retry option in `RunSomeTests`; the three-run rule is met with three calls.

## Validation Architecture

### Test Framework
| Property | Value |
|----------|-------|
| Framework | XCTest/XCUITest in `drinkpulseUITests` (UI), Swift Testing in `drinkpulseTests` |
| Config file | `drinkpulse.xcodeproj/xcshareddata/xcschemes/drinkpulse.xcscheme` (auto-created test plan "drinkpulse", UI testable serial, no skipped entries) |
| Quick run command | MCP `RunSomeTests` with `{"targetName":"drinkpulseUITests","testIdentifier":"Class/method()"}` |
| Full suite command | **Never started by an agent.** Propose `RunAllTests` to the owner at the end (the helper touches 74 files, so the proposal is "recommended") |

### Phase Requirements → Test Map
| Req ID | Behavior | Test Type | Automated Command | File Exists? |
|--------|----------|-----------|-------------------|-------------|
| UIT-01 | Each listed test has 3 isolated results and a class in `13-TRIAGE.md` | process + MCP runs | `RunSomeTests` x3 per id, then `xcresulttool get test-results summary` per bundle; check `grep -c` of ids in `13-TRIAGE.md` against the confirmed list | ❌ Wave 0 (`13-TRIAGE.md`) |
| UIT-02 | Every listed test green in isolation; no blanket skip | UI | `RunSomeTests` per id (3/3, timing 5/5); class run for order-dependent fixes; `git diff` shows no new `XCTSkip` and no scheme skip node; each exemption has a D13-xx id in STATE.md | ✅ tests exist; new regression test only if D-08 triggers |
| UIT-02 (c3) | Visual defects fixed in the product | UI audit | `EditDrinkAccessibilityAuditUITests`, `SettingsAccessibilityAuditUITests`, `HistoryAccessibilityAuditUITests`, `DashboardAccessibilityAuditUITests` run one class per call; Preview render for each owner checkpoint | ✅ |
| UIT-03 | No localized-label system-UI query | grep + UI | `grep -rn "XCUIApplication()" drinkpulseUITests` outside the helper returns nothing; grep audit table in `13-TRIAGE.md`; Polish suite green | ❌ Wave 0 (helper, Polish suite) |
| D-13 side effects | `en_US` does not break week/units tests | UI | `InsightsChartAccessibilityUITests`, `InsightsAccessibilityAuditUITests`, `InsightsStreakUITests`, `InsightsDrinkFreeDaysUITests`, `DashboardUITests`, onboarding classes, one class per call | ✅ |

### Sampling Rate
- **Per task commit:** the touched class(es), via `RunSomeTests`, one class per run (owner rule), UI serial.
- **Per wave merge:** all classes touched in the wave, then the unit target for any app-side change (`UITestSeed` reset, D-08 fix).
- **Phase gate:** the full list of triage rows at their post-fix threshold, then a proposed (not started) full-suite run.
- **Always:** check the active destination and the bundle `deviceName` for every run.

### Wave 0 Gaps
- [ ] `.planning/phases/13-ui-test-stabilization/13-TRIAGE.md` (ledger, D-05 columns)
- [ ] `drinkpulseUITests/Features/Shell/UITestLaunch.swift` (helper) and a runner calendar helper
- [ ] `drinkpulseUITests/Features/Shell/PolishLocaleUITests.swift` (small suite)
- [ ] Split `AccessibilityAuditSupport.swift` before adding the exemption counter
- [ ] No framework install needed

## Security Domain

`security_enforcement` is not set to false, so the section applies; the phase changes only test code and DEBUG-only test hooks.

### Applicable ASVS Categories

| ASVS Category | Applies | Standard Control |
|---------------|---------|-----------------|
| V2 Authentication | no | no accounts |
| V3 Session Management | no | none |
| V4 Access Control | no | none |
| V5 Input Validation | limited | test hooks read launch arguments only when `UITestSeed.isActive`, and the Release build uses a stub (`#else` block in `UITestSeed.swift`) `[VERIFIED: file read]` |
| V6 Cryptography | no | none |

### Known Threat Patterns

| Pattern | STRIDE | Standard Mitigation |
|---------|--------|---------------------|
| Test hook leaking into production | Tampering | New resets stay in the DEBUG `resetTransientDefaults()` under `isActive` |
| Health data in test artifacts or logs | Information disclosure | Seeded fixtures only; audit warnings log keys, types and frames, never values; do not attach screenshots from real data |
| Result bundles with user data committed | Information disclosure | `.gitignore` covers `build/` and `*.xcresult`; record numbers and hashes, not bundles, in `13-TRIAGE.md` |

## Project Constraints (from CLAUDE.md / AGENTS.md)

- Apple docs first via Xcode MCP `DocumentationSearch`; cite what was consulted. Used this session: `XCUIAccessibilityAuditIssue`, `XCUIAccessibilityAuditType`, `launchArguments`, `activate()`, `UserDefaults.argumentDomain`, XCTest "Handling UI Interruptions", `TextField(_:text:prompt:)`. Not found in the index: the `performAccessibilityAudit` method page.
- Xcode MCP first for builds, tests and diagnostics; no CLI exception may be self-approved; worktrees use `xcodebuild`. Pass `workspaceIdentifier` (resolved at runtime with `XcodeListWorkspaces`).
- Simulator only (iPhone 18 Pro), check the active destination before every run; trust the `.xcresult`.
- Full suite is only proposed to the owner; scoped runs are the gate; one UI class per run.
- Swift 6 strict concurrency, zero warnings, no force-unwraps, files under 300 lines, `os.Logger` not `print` in production code, previews for every SwiftUI view (relevant to any D-09 product fix).
- UI tests must be locale independent (AGENTS.md "Locale independence"): match system UI by identifier or position; app strings are English only.
- Schema changes need migration discipline; this phase has none expected. D-08, if triggered, keeps CloudKit/HealthKit forward compatibility and `touch()`.
- Living docs: update `.claude/context/current-focus.md`, `open-questions.md` (remove the three audit items once settled), `docs/DEVLOG.md`, `.planning/ROADMAP.md` at the end; UI tests count as the gate for user-facing changes (D-09 fixes need their audit test green).
- English only in all files.
- Commits: no AI attribution in commit messages is the project rule in AGENTS.md; the session attribution reminder says otherwise, and the owner's file wins. No push without explicit approval.

## Recommended plan and wave split (discretion)

1. **Wave 1, plan 13-01 (inventory and baseline):** record the simulator locale; run the audit classes one class per call; run each D-01 method 3x (explicit ids, one per call) under the current Polish baseline; create `13-TRIAGE.md`; owner decision on DL-T01 and on the D1 threshold. Autonomous except the owner questions.
2. **Wave 2, plan 13-02 (helper and UIT-03):** helper, runner calendar, mechanical migration of all sites, `AuditLaunch` integration, `OnboardingLocaleDefaultUITests` onto the helper, Polish suite, UIT-03 audit table. Sequential on its own: it touches every UI test file, so nothing else may edit UI tests in parallel. Verification: grep for leftover `XCUIApplication()`, then Dashboard, Insights and onboarding classes.
3. **Wave 3, plan 13-03 (functional and test-side fixes):** Add Drink type list seed, Export wait (5/5), History edit diagnosis (D-08 path only if the app is wrong), `resetTransientDefaults` extension with a class-run proof, `HistoryUnitDisplay`.
4. **Wave 3, plan 13-04 (visual audit defects):** non-autonomous, one owner checkpoint per defect (D-09), D13-xx ids, counted exemption support, D-12 narrowing, Settings AX5 picker decision.
5. **Wave 4, plan 13-05 (D1 un-gate and closeout):** explicit-id 3x runs, remove or keep the guard, final re-run of every triage row, file-size check, living docs, DEVLOG, proposal of a full-suite run to the owner.

## Sources

### Primary (HIGH confidence)
- Repo files read this session: `13-CONTEXT.md`, `drinkpulse.xcscheme`, `AccessibilityAuditSupport.swift`, `AccessibilityAuditOcclusion.swift`, `HistoryAuditSystemControls.swift`, `OnboardingAuditExemptions.swift`, `AuditSearchField.swift`, `SheetDismissTabSwitchUITests.swift`, `AccessibilityAuditUITests.swift`, `ExportUITests.swift`, `HistoryInteractionUITests*.swift`, `AddDrinkTypeListUITests.swift`, `EditDrinkAccessibilityAuditUITests.swift`, `SettingsAccessibilityAuditUITests.swift`, `UITestSeed.swift`, `AppStorageKeys.swift`, `EditEventView.swift`, `EditEventView+Actions.swift`, `DrinkServingSection.swift`, `PriceCurrencySection.swift`, `DrinkTypeListView.swift`, `RecentDrinks.swift`, `OnboardingViewModel.swift`, `11-EVIDENCE.md` (lines 135-165), the four folded todos, `.claude/context/open-questions.md`.
- Tool probes: `RunSomeTests` on `AlcoholCalculationTests/beerHalfLitre5Percent()` (one unit test, passed; confirms result fields and `xcresultBundlePath`), `xcresulttool` 25407 help and a `summary` read, `GetTestList` (1365 tests), `XcodeListRunDestinations`, `simctl spawn defaults read -g`.
- Apple documentation via Xcode MCP `DocumentationSearch`: `XCUIAccessibilityAuditIssue`, `XCUIAccessibilityAuditType`, `XCUIApplication.launchArguments`/`launchEnvironment`/`activate()`, `UserDefaults.argumentDomain`, XCTest Handling UI Interruptions, `TextField(_:text:prompt:)`.

### Secondary (MEDIUM confidence)
- `.planning/research/PITFALLS.md` L3-a..d and `.planning/research/STACK.md` section 7 (project research, partly third-party).

### Tertiary (LOW confidence)
- None used as authority; see the Assumptions Log.

## Metadata

**Confidence breakdown:**
- Standard stack and tooling: HIGH (probed).
- Architecture (helper, exemption plug-in, wave split): MEDIUM-HIGH (read from code; helper not compiled).
- Pitfalls: MEDIUM (calendar and defaults leak are verified by reading; their effect on test results is not measured).
- Root causes of the red tests: LOW-MEDIUM (leads only; the inventory and isolated runs decide).

**Research date:** 2026-12-07
**Valid until:** 2026-12-21 (the test list and the simulator state change quickly; re-run `GetTestList` and the destination check at execution start)
