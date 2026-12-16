# Project Instructions

## Apple-platform source-of-truth policy

For every Swift, SwiftUI, Xcode, XCTest/XCUITest, iOS SDK, Simulator, accessibility, or other Apple-framework decision:

1. Consult official Apple documentation first, using Xcode MCP `DocumentationSearch` whenever it is available; use `developer.apple.com` only if Xcode MCP cannot provide the needed documentation.
2. Use Xcode MCP for workspace reads, diagnostics, builds, tests, and device/simulator interaction whenever it is available.
   - Exception — git worktrees: Xcode MCP (`xcrun mcpbridge`) acts on the project open in Xcode, which is the main checkout. An agent working in a worktree (for example `.claude/worktrees/agent-*`) must build and test that worktree with `xcodebuild`. This is expected behavior, not an MCP failure; do not report it as one.
   - Xcode MCP needs a running Xcode with `drinkpulse.xcodeproj` open. If MCP is unavailable for that reason, ask the owner to open the project instead of falling back to the CLI.
   - Always pass `workspaceIdentifier` to Xcode MCP tools that accept it. Resolve it at runtime: call `XcodeListWorkspaces` first and take the entry whose `workspacePath` ends with `drinkpulse.xcodeproj` (in a worktree, see the exception above). Without it, tools such as `XcodeListSchemes` fail with "workspaceIdentifier is required … No workspaces are currently open" even when the project is open. Never hard-code the identifier or a machine-specific path in docs or code.
3. Use compiler diagnostics to verify an implementation, never as a substitute for official API documentation.
4. Skills, plugins, and third-party sources may add implementation context, but must not replace Apple documentation or independently determine an API migration/replacement decision.
5. Record the official source, API availability, and rationale for every Apple API change.

Never infer that an API is deprecated, obsolete, or replaceable merely because it is old.

## Project

iOS app for tracking personal alcohol consumption and comparing it
against health guidelines (WHO + country profiles). Privacy-first,
offline-first, no account required.

Target: iPhone first. iPad and Apple Watch later.
Minimum deployment: iOS 27.0.

## Documentation to consult before starting

Before working on anything substantial, read in this order:

1. `.claude/context/current-focus.md` — what we're working on right now
2. `.claude/context/open-questions.md` — unresolved decisions
3. `.planning/PROJECT.md` — product vision, scope, requirements
4. `.planning/ROADMAP.md` — active milestone phases and progress
5. `docs/plans/INDEX.md` — pre-GSD plan history (anything `in-progress`)
6. `docs/domain.md` — domain rules (alcohol calculations, guidelines, units)
7. `docs/architecture.md` — system architecture and patterns
8. `docs/decisions/` — ADRs for significant technical decisions

If you're picking up mid-task, check `docs/DEVLOG.md` for the latest entry.

**While reading, watch for contradictions** between docs and the
current state of the code. If you spot one, surface it before
starting the task — outdated docs cause bad assumptions.

## No guessing: verify against official Apple docs before implementing

Never guess how to implement an unfamiliar API, framework behavior, or
platform mechanic. Before implementing, consult official Apple documentation
through Xcode MCP `DocumentationSearch`; use developer.apple.com only when
MCP documentation is unavailable. Check the exact iOS version this project
targets (currently iOS 27) — API availability, deprecations, and behavior
change by OS version.

When official docs are incomplete, ambiguous, or don't cover a specific edge
case, reputable third-party iOS developer resources may supplement the
research — but Apple's own documentation remains the primary source of truth
and Xcode MCP remains the preferred project/API interface.

This applies to research and planning steps too (`/gsd-phase-researcher`,
`/gsd-ai-researcher`, any research/planning agent), not just ad-hoc
implementation — cite what was actually looked up, not assumed.

## Use skills only as supplementary implementation guidance

Before planning or researching a feature — GSD workflow or ad-hoc — identify
relevant installed skills/plugins only after consulting Apple documentation
and Xcode MCP. For example, `swiftui-expert-skill` may help with SwiftUI view
design, state flow, list/ForEach identity, performance, Liquid Glass, or
Instruments, but it supplements rather than replaces Apple documentation.
This applies to planning and research agents too: cite the official source
actually consulted, not a skill's secondary summary.

## Documentation update model

Project documentation falls into three categories. Each has different
update rules.

### Append-only (history)
Never edited, only appended to. Old entries stay forever.
- `docs/DEVLOG.md` — session log
- `docs/plans/NNNN-*/execution.md` — execution journal
- `docs/plans/NNNN-*/retrospective.md` — post-completion analysis

### Immutable after freeze
Editable while in `draft` status, frozen after that.
- `docs/plans/NNNN-*/plan.md`
- `docs/decisions/NNNN-*.md` (ADRs — accepted = frozen)

### Living documents (must reflect current state)
These describe the project AS IT IS NOW. Outdated = broken.
Update whenever the reality they describe changes.

| File | Triggers update when... |
|------|------------------------|
| `README.md` | Public-facing facts change: features list, stack, build commands, project structure, status |
| `.planning/PROJECT.md` | Vision, scope, in/out-of-scope items, target users change |
| `docs/architecture.md` | New layer, pattern, module boundary, or architectural rule is introduced or changed |
| `docs/domain.md` | Domain rules change: calculations, units, guideline definitions, entity relationships |
| `.planning/ROADMAP.md` | Item completed, scope shifted, priority changed |
| `.claude/context/current-focus.md` | Active focus changes |
| `.claude/context/open-questions.md` | Question added or resolved |

### Living docs are part of the change
If you change code that contradicts what a living doc says, the doc
update is part of the same task — not a follow-up. The task is not
done until the doc matches reality.

### Language: English only
**All documentation and notes — every `.md` file, plus `plan.md`,
`execution.md`, `retrospective.md`, ADRs, DEVLOG entries, context files,
and any code comments — must be written in English.** No other language,
even for quick notes or session logs. This applies to new content and to
appended history entries going forward.

Historical Polish-language content was normalized to English on
2026-06-14 by explicit instruction (a one-time exception to the
append-only / frozen-plan immutability rules — facts, dates, and
structure were preserved; only the language was changed). The
immutability rules otherwise still hold; do not re-edit those files
except to append new (English) entries.

## Stack (non-negotiable)

- **UI**: SwiftUI first. UIKit is allowed only in these three existing
  areas (rationale in ADR-0014, ADR-0015, ADR-0016):
  - **Shell tab bar** (`Features/Shell/`, ADR-0014): outline icons with a
    filled selected icon (a product decision; SwiftUI `Tab` has no selected
    image) and a tab bar reveal that follows the swipe back (needs the
    UIKit transition coordinator).
  - **History header** (`Features/History/Header/`, ADR-0015): works around
    an iOS 27.2 SwiftUI toolbar defect; recheck on each new iOS release and
    propose a return to SwiftUI when the defect is gone.
  - **History calendar** (`DecoratedCalendar`, `UICalendarView`): SwiftUI
    `DatePicker` cannot decorate dates.

  Fixes and maintenance inside these areas are fine. **Do not extend UIKit,
  write new UIKit components, or rewrite existing SwiftUI code in UIKit**
  unless I explicitly ask for it or it is absolutely necessary. In both
  cases, **ask me for approval first**, with a list of pros, cons and
  alternatives (including the SwiftUI options checked in Apple
  documentation). Do not start before I approve.
- **State**: `@Observable` macro (Observation framework). Do NOT use
  `ObservableObject` / `@Published` / `@StateObject`.
- **Persistence**: SwiftData. Do NOT propose CoreData.
- **Sync**: CloudKit via SwiftData's built-in CloudKit integration.
- **Charts**: Swift Charts.
- **Concurrency**: async/await + structured concurrency. Strict
  concurrency checking is on. Respect `@MainActor` isolation.
- **Navigation**: `NavigationStack` / `NavigationSplitView`.
- **DI**: Lightweight manual DI via environment values. No DI framework.

## Domain model (canonical)

The unit of truth is **grams of pure alcohol**. Every other measure
(standard drinks, units, BAC) is derived. Never store derived values
as primary data.

Core entities:
- `DrinkTemplate` — reusable preset (type, default volume, ABV, icon).
- `ConsumptionEvent` — a single drink consumed at a point in time.
  References a template OR carries an ad-hoc snapshot of its fields.
- `UserProfile` — body weight, sex, country guideline choice,
  unit system (metric/imperial), weekly goal.
- `GuidelineLimits` — value type (not SwiftData); thresholds computed on the fly
  by `GuidelineChoice.limits(for: BiologicalSex)`. Never stored in the database.

**Important**: keep templates and events separate. Editing a template
must never retroactively change past events.

## Calculations

- **Mass of pure alcohol (g)** = volume_ml × quantity × ABV × density.
  ABV is stored as a plain fraction (0.0–1.0), e.g. 0.05 for 5% beer.
  `quantity` is the number of identical single portions in one log (the
  per-portion volume lives in `volumeMl` — never fold the count into volume).
- **Density depends on the display mode and the selected guideline**
  (`AlcoholUnit.density(for:)`, ADR-0006 / plan-0029, amending ADR-0005), keyed to
  make the unit math land on clean numbers:
  - `.grams` (any guideline) → **0.789** (scientific ethanol at 20 °C):
    500 ml × 5% = 19.725 g.
  - `.standardDrinks` with WHO, DE, AU, UK or custom → **0.8**: 500 ml × 5% = 20.0 g
    = exactly 2.0 standard drinks (WHO/DE/AU, 10 g each) / 2.5 UK units. UK unit
    size = 8.0 g; UK weekly limit = 14 × 8.0 = 112 g.
  - `.standardDrinks` with US or CA → **0.789**: US 355 ml × 5% = 14.00475 g =
    100.034% of the 14 g US standard drink; CA 341 ml × 5% = 13.45245 g = 100.018%
    of 13.45 g. These are not exact (see the tolerance bullet below).
  - `AlcoholUnit` has exactly two cases, `grams` and `standardDrinks`; the UK shows
    "units" through `unitLabel(for:)`, not through a separate case. Details in
    `docs/domain.md`.
- **Physical mass always uses 0.789** (`AlcoholUnit.physicalDensityGramsPerMl`),
  via `ConsumptionEvent.pureAlcoholGrams`. Calories use it unconditionally so kcal
  never shift when the user toggles units. **BAC, when added, must also use 0.789**
  — never the display-unit density.
- Guideline limits stay in **physical grams**; consumption (mode-mass) is compared
  directly to them. In `.standardDrinks` mode with the EU/UK guidelines
  (WHO/DE/AU/UK/custom, 0.8 density) this is an intended ~1.4% convention offset
  (one beer = 100% of the WHO daily limit); US/CA have no offset (consumption and
  limits both at 0.789). Percentages/risk are computed exactly and formatted only
  at the leaf — there is no display-rounding layer. The upper limit threshold
  carries a relative tolerance of 0.0005 through `RiskLevel.isOverLimit(pct:)`
  (owner decision 2026-12-05), so one nominal US/CA drink at a one-drink limit
  reads "at the limit", not "over"; details, the two accepted compromises and
  the CA 43 ml exception are in `docs/domain.md`.
- **BAC** uses Widmark with sex-specific r factor. ALWAYS:
  - Label BAC output as an estimate, not medical advice.
  - Show units clearly: app uses **‰ (per mille)** by default in EU
    builds, **% BAC** in US. Never mix.
  - Account for elimination over time (~0.15‰/hour, configurable).
- I will hand-verify every calculation change. Do not refactor the
  calculation module without flagging it explicitly.

## Architecture

- MVVM with `@Observable` view models.
- **Data access**: views query SwiftData with `@Query` and perform simple
  mutations (insert/delete) directly via `@Environment(\.modelContext)`.
  View models are `@Observable @MainActor` and **stateless w.r.t.
  persistence** — they receive `[ConsumptionEvent]` / `UserProfile?` as
  injected plain values and never own a `ModelContext`. There is **no
  repository layer** (the original repository design in ADR-0003 was
  superseded by ADR-0004 — see `docs/decisions/`). Do not introduce one.
- **Services layer** (`Services/`): platform/system capabilities
  (notifications, Health, file IO) are wrapped behind a protocol and exposed
  as `@MainActor` service types, so view models/views depend on the
  abstraction, not the framework. See ADR for the services layer.
- One feature = one folder: `Features/Dashboard/`, `Features/AddDrink/`,
  etc. Each contains View, ViewModel, and feature-local components.
- Shared design system in `DesignSystem/` (tokens, components, modifiers).
- Shared domain in `Domain/` (models, calculations, guideline engine).
- `architecture.md` is the authoritative, up-to-date description of layers
  and boundaries; consult it before adding a new file outside an existing
  feature.

## Conventions

- Swift 6 strict concurrency. Fix warnings, do not suppress them.
- Prefer value types. Use classes only for `@Observable` view models
  and SwiftData models.
- No force-unwraps in production code. `try!` only in previews/tests.
- All user-facing strings go through `String(localized:)`. English (en) only — no other languages.
- File header comment is not needed.
- **File size limit**: keep files under 300 lines. Aim for ~200.
  Hard ceiling is 300; if you cross it, split the file.
- **How to split**:
  - SwiftUI views: extract subviews into separate files in a
    `Components/` subfolder of the feature.
  - View models: extract logic into helper types or extensions
    in separate files (e.g. `DashboardViewModel+Calculations.swift`).
  - Domain types: split by responsibility, not by line count
    (e.g. `DrinkTemplate.swift` + `DrinkTemplate+Validation.swift`
    + `DrinkTemplate+Previews.swift`).
  - Long enums or constants: move to a dedicated file.
- **Previews** can live in the same file if short (~30 lines),
  otherwise extract to `Foo+Previews.swift`.
- One concept per file. If a file name needs "And" or "&", split it.
- Previews are mandatory for every SwiftUI view, with mock data.

## File size enforcement

Files over 300 lines must be split before declaring a task done.
This is part of the end-of-task checklist — run:

```bash
find drinkpulse drinkpulseTests drinkpulseUITests -name "*.swift" -not -path "*/Preview Content/*" \
  | xargs wc -l | awk '$1 > 300 {print}'
```

If anything is reported, split it. The only exception is auto-generated
files (e.g. localization strings), which should be excluded by path.

## Accessibility (required, not optional)

- Every interactive element has a meaningful `accessibilityLabel`.
- Charts have `accessibilityChartDescriptor` or equivalent summary.
- Respect Dynamic Type up to AX5. Test layouts at largest sizes.
- Honor `reduceMotion` for animations.
- Minimum contrast ratio 4.5:1 for body, 3:1 for large text.

## Engineering standards (non-functional)

These are enforceable requirements, not aspirations. They apply to every
non-trivial change and are part of the end-of-task review.

### Privacy & security (privacy-first is a product promise)

- **On-device only.** No network calls except SwiftData's CloudKit sync.
  Never add a URL request, socket, or third-party SDK. If a task seems to
  need the network, stop and ask.
- **Health data is sensitive.** Consumption events, notes, body metrics
  (weight, sex), and goals are personal health data. Treat every
  field as such: no logging, no telemetry, no leaving the device.
- **Data Protection.** Rely on SwiftData/iOS file protection defaults; do
  not weaken file protection or write app data outside the app container.
  Export files (see export/import feature) contain full user history —
  treat them as sensitive output, never auto-upload or cache them.
- **No analytics, no crash reporters, no ad/attribution SDKs** (also in
  "Out of scope"). Diagnostics use Apple's on-device tooling only.
- **No secrets in the repo.** No API keys, tokens, or credentials — the app
  has no backend, so there should be none to commit.

### Logging & observability

- Use `os.Logger` (`import OSLog`) with a stable subsystem
  (`com.drinkpulse.app`) and a per-area `category`. No `print(...)` in
  production code (previews/tests may use it sparingly).
- **Never log PII / health data.** Do not log drink contents, notes, body
  metrics, prices, timestamps tied to a person, or full model objects. Log
  identifiers, counts, enum cases, and error categories — not values. Mark
  any interpolation of user data `privacy: .private` (the default for
  non-numeric) and never override to `.public` for user data.
- Errors are typed (`enum ...: Error`) and either handled meaningfully or
  surfaced to the user. No empty `catch {}`, no swallowing with `try?`
  unless the failure is genuinely ignorable and a comment says why.

### Quality gates (CI-equivalent — must pass before "done")

- `xcodebuild build` is clean: **zero warnings**. Swift 6 strict-concurrency
  warnings are fixed at the source, never suppressed.
- Tests green and coverage meets the per-layer targets in the Testing
  section. Below threshold blocks completion. During phase/task work, a
  **scoped** `xcodebuild test -only-testing:` run covering the changed
  area's test class(es) satisfies this gate — the full suite (~25 min) is
  not required after every phase.
- **Full suite (`RunAllTests` / full `xcodebuild test`): always propose,
  never decide.** An agent never starts a full-suite run on its own — not
  even when a plan, a gate, or the criteria below call for it. At the end of
  every non-trivial task, the agent proposes a full-suite run to the owner
  and states whether it is recommended and why. Recommended when: 3+ test
  classes are affected, OR the change touches shared/Domain-layer code
  (calculations, guideline engine, unit conversions — anything many features
  depend on), OR at a natural checkpoint (milestone close, before a
  real-device or release build). The owner always makes the choice (full
  suite, unit-only `drinkpulseTests`, or skip); record the decision in the
  task's `execution.md` / SUMMARY or the DEVLOG entry.
- No file over the 300-line ceiling (run the find command).
- No force-unwraps / `try!` in production code (previews/tests excepted).
- These checks are the definition of done; treat them as if a CI pipeline
  rejects the merge otherwise.

### Change hygiene & reversibility

- Schema changes to SwiftData models require a migration plan **before**
  shipping (see the open SwiftData-migration question). A dev-only
  store-wipe fallback is acceptable in development only and must be called
  out explicitly — never as the App Store strategy.
- **NEVER edit a shipped/committed `VersionedSchema` in place.** Every change to
  the `@Model` shape (add/remove/rename a stored property or attribute, change a
  type, change a relationship) **MUST** be a **new schema version + a new
  `MigrationStage`** — at the moment of committing, the previous shape is frozen as
  its own self-contained `SchemaVN` snapshot and the live classes become
  `SchemaV(N+1)`. Amending an existing version keeps its version number but changes
  its schema hash, so any device already on that version reports **"Cannot use
  staged migration with an unknown model version"** and falls into store recovery
  (data moved aside). This is forbidden **even for local/physical-device testing** —
  it already cost real data once. **The ONLY exception:** I explicitly write that
  the current in-progress migration should be **AMENDed** (i.e. the schema has not
  been installed on any device yet, so amending the not-yet-shipped version is
  safe). Absent that explicit instruction, default to a new version. When in doubt,
  add a version — never amend.
- **Forward-compat with CloudKit AND HealthKit is mandatory.** Every schema,
  `@Model`, domain type, or entity change — new or edited — MUST keep the model
  ready for both integrations, even while they are OFF. Concretely:
  - **CloudKit-safe shape**: no `@Attribute(.unique)`; every stored property is
    optional or has a default; no required to-one inverse without a default; only
    CloudKit-supported types/relationships. (This is what plan-0023 Phase A
    established — do not regress it.)
  - **LWW identity preserved**: keep the `uuid` identity + `modifiedDate` LWW
    contract; new mutators call `touch()`; new editable fields bump `modifiedDate`.
  - **HealthKit-aware**: keep grams of pure alcohol the unit of truth so a
    `dietaryAlcohol` write is a pure derivation; device-local identifiers (e.g.
    `healthKitUUID`) are NOT synced and NOT exported — treat a foreign/absent
    sample id as "write fresh".
  If a change cannot satisfy this, stop and flag it before writing code — a
  CloudKit- or HealthKit-incompatible model is a defect, not a later cleanup.
- Anything outward-facing or hard to reverse (pushing, releasing, deleting
  user data, enabling CloudKit) needs explicit per-action approval — see
  "Git commits & push".
- Prefer additive, backward-compatible changes. When a change is
  destructive or one-way (e.g. enabling CloudKit, removing a stored
  property), state that plainly and propose before doing it.

## What to ask before assuming

- New screen → ask which navigation context it lives in.
- New domain field → ask if it needs a SwiftData migration.
- Anything touching BAC, guidelines, or sync conflict resolution →
  propose, do NOT implement until I confirm.
- Unclear whether a change needs a plan (see below) → ask.

## Plan-driven development

For any **new feature** or **significant refactor**, create a plan in
`docs/plans/NNNN-kebab-title/` before writing code. Trivial changes
(typos, small bugfixes, formatting, single-line tweaks) do not require
a plan.

### Lifecycle
Each plan has four possible statuses tracked via the `Status` field:

1. **draft** — `plan.md` is editable. Iterate freely.
2. **in-progress** — `plan.md` is FROZEN. Add `Frozen: YYYY-MM-DD` to
   the header. All deviations, discoveries, and changes go into
   `execution.md` as dated append-only entries.
3. **completed** — `retrospective.md` is created. Folder is closed.
4. **abandoned** or **superseded by NNNN** — kept in the repo as
   project history. Never deleted.

### Immutability rules
- Once `plan.md` is frozen, do NOT edit it. Even typos stay.
- All changes during execution go into `execution.md`.
- If the plan turns out fundamentally wrong, mark `superseded by NNNN`
  and create a new plan. Never rewrite a frozen plan.

### Numbering & index
Sequential, zero-padded to 4 digits: `0001-domain-models/`. Check
`docs/plans/INDEX.md` for the next number before creating a new plan.
Update INDEX.md after every status change.

### Commit messages
Reference the active plan in commits: `[plan-0007] add ABV validator`.

### Templates
See `docs/plans/README.md` for plan.md / execution.md / retrospective.md
templates and sizing guidance (small / medium / large).

## Testing (mandatory)

**Minimum 90% line coverage on testable code.** Tests live in
`drinkpulseTests/` and must be kept passing at all times.

### Test organization (mirror the source tree)
Both test targets **must mirror the production folder structure by
feature**, so a test's location is derived from the location of the code
it covers — never a flat dump in the target root.

- A test for code under `drinkpulse/<Path>/Foo.swift` lives under the
  matching `<Path>/` inside its test target. Examples:
  - `drinkpulse/Domain/AlcoholUnit.swift`
    → `drinkpulseTests/Domain/AlcoholUnitTests.swift`
  - `drinkpulse/Domain/DataTransfer/DataExporter.swift`
    → `drinkpulseTests/Domain/DataTransfer/DataExportImportTests.swift`
  - `drinkpulse/Features/Dashboard/DashboardViewModel.swift`
    → `drinkpulseTests/Features/Dashboard/DashboardViewModelTests.swift`
  - `drinkpulse/Features/History/EditEventView.swift` (UI flow)
    → `drinkpulseUITests/Features/History/EditVolumeIntegrityUITests.swift`
- Unit tests go in `drinkpulseTests/` (mirroring `Domain/`,
  `Features/<X>/`, `Services/`, …); UI tests go in
  `drinkpulseUITests/Features/<X>/`.
- **Every new test file must be placed in its feature/layer folder at
  creation time.** Do not add it to the target root "for now" — there is
  no flat-then-sort step.
- All three targets (`drinkpulse`, `drinkpulseTests`, `drinkpulseUITests`)
  are `PBXFileSystemSynchronizedRootGroup`s, so on-disk folders map
  straight into the target with no `project.pbxproj` edits — creating the
  file in the right folder is the whole job.

### Coverage targets
- **Domain layer** (`Domain/`): 100% — every calculation, validator,
  guideline rule, unit conversion. No exceptions.
- **View models**: ≥90% — every non-trivial branch in business logic.
- **Services** (`Services/`): ≥85% — happy paths plus error/denied paths,
  exercised through the service's injected protocol (mock the platform
  capability, not the service). Thin framework adapters are excluded.
- **Overall project (testable code)**: ≥90%.

Untestable code (SwiftUI view layouts, SwiftData persistence
internals, `@main` entry point) is excluded from the denominator —
see "What does NOT require unit tests" below.

### Local iOS 27 simulator destination

Before running coverage, build, or test commands, select an available iOS 27
simulator on this Mac and use its identifier below:

```bash
xcrun simctl list devices available
export LOCAL_IOS_27_UDID='<selected-local-ios-27-simulator-udid>'
xcrun simctl bootstatus "$LOCAL_IOS_27_UDID" -b
```

The [Phase 08 baseline record](.planning/phases/08-ios-27-baseline-api-inventory/08-BASELINE.md)
retains the immutable capture command, toolchain, result, and capture
environment. Its simulator identifier is intentionally machine-specific and is
not a general destination.

### Coverage is enforced
Coverage is checked in the end-of-task checklist. Anything below
threshold blocks task completion. Use:

```bash
xcodebuild test -project drinkpulse.xcodeproj -scheme drinkpulse -configuration Debug \
  -destination "platform=iOS Simulator,id=$LOCAL_IOS_27_UDID" \
  -enableCodeCoverage YES \
  -derivedDataPath build/

xcrun xccov view --report --only-targets \
  build/Logs/Test/*.xcresult
```

### What must be tested
- All domain calculations (alcohol grams, BAC, guideline limits,
  unit conversions, elimination over time).
- All pure functions and computed values in the domain layer.
- All validators and value-type initializers that reject invalid input.
- Business logic in view models and helpers that does not depend on SwiftUI.
- Service logic: scheduling/cancellation, idempotency, authorization-denied
  and error paths — exercised through the injected protocol fake.
- Edge cases: zero values, negative values, out-of-range inputs,
  empty collections, nil optionals, boundary conditions (e.g. ABV
  exactly 0.0, 1.0), category changes in pickers, timezone boundaries.
- Regression tests for every fixed bug.

### When to write tests
- **New feature**: write tests before or alongside the implementation.
  Do not declare a feature done without tests meeting the coverage
  target for its layer.
- **Bug fix**: write a failing test that reproduces the bug first,
  then fix it.
- **Changed logic**: update existing tests to match the new behaviour
  before shipping the change.
- **Found uncovered code during audit**: add tests in the same task.
  Do not file a "TODO: add tests" — that's how coverage rots.

### Test quality rules
- One assertion concept per test. Multiple `XCTAssert` lines are fine
  if they verify the same logical claim.
- Test names describe behaviour, not implementation:
  `test_pureAlcohol_returnsZero_whenABVIsZero` not `test_calc1`.
- Swift Testing (`@Test`, `#expect`) is the default for every new test, unit and
  UI. Keep legacy XCTest for tests already written in that style. For UI tests see
  "Framework for UI tests" below: a known Xcode defect currently forces an exception.
- Mock at the service / data-access boundary (the injected protocol),
  not below. Domain calculations are tested with real inputs, not mocks.
- No tests that just exercise getters/setters or framework code.
  Test behaviour, not syntax.

### What does NOT require unit tests
- Pure layout / SwiftUI view structure (covered by Xcode Previews).
- SwiftData persistence internals (integration concern).
- `@main` entry point and app-level wiring.
- Auto-generated localization accessors.
- Pure presentation modifiers without logic.

These are excluded from the coverage denominator. Everything else counts.

### UI tests (mandatory for every user-facing feature)

Unit tests cover logic; they do **not** prove a screen wires that logic
to what the user actually sees and taps. **Every user-facing feature —
any new screen, any change to an existing screen's behaviour, controls,
or displayed values — requires at least one UI test** in the
`drinkpulseUITests` target (XCUIAutomation) exercising the real flow end to
end. This is part of the definition of done, not a follow-up.

- **Framework for UI tests**: prefer Swift Testing with `XCUIAutomation`
  (`import Testing`, `import XCUIAutomation`, `@MainActor @Suite(.serialized)`),
  supported since Xcode 27.3 (release notes, 95593221). There is no separate SwiftUI
  testing framework. Use XCTest only for what Swift Testing cannot do.
  - **Current exception (Xcode 27.3, 27C47)**: from the second `launch()` in a run,
    `XCUIAutomation` may not attach to the app, so the tests fail (FB25692723, reproduced
    2026-12-16; terminate-and-wait did not help). Until Apple fixes it, write UI tests
    that launch the app in XCTest.
  - **Recheck on every new Xcode**: port `ReminderSettingsUITests` to Swift Testing and
    run it. If it passes repeatedly, remove this exception and write new UI tests in
    Swift Testing.
- **What a UI test must assert**: the user-visible outcome of the
  feature's primary flow — the value shown, the control's effect, the
  navigation that results. For features with a data-integrity or
  irreversible-action risk (e.g. an edit that could silently rewrite
  stored data), the regression must be pinned by a UI test driving the
  real screen, not only a unit test of the underlying function.
- **Run them**: UI tests run under the same `xcodebuild test` command;
  they live in the `drinkpulseUITests` scheme target.
- **All three targets are file-system-synchronized** — `drinkpulse`,
  `drinkpulseTests`, and `drinkpulseUITests` are each a
  `PBXFileSystemSynchronizedRootGroup`, so any `.swift` file dropped into
  their folder tree (including the feature subfolders required by "Test
  organization" above) is auto-included with **no `project.pbxproj`
  edits**. There is no longer a manual Sources-build-phase registration
  step. Still verify a new test actually executes (its name appears in the
  test log), don't just trust a green run.
- **Locale independence**: the simulator's *system* locale may not be
  English (it is currently Polish). Never match system-process UI (save
  panels, share sheets, system alerts) by localized label — key off
  stable element identifiers or button position. The app's own strings
  are English-only, so asserting on app-rendered text is safe.
- **Test hooks**: drive state through launch arguments
  (e.g. `-dp_onboarding_done YES`) or a gated test-only seeding/reset
  hook keyed on a launch argument. Such hooks are acceptable when gated
  on a launch argument and must never seed real PII or run in production
  paths. Prefer driving the real UI over back-door state where feasible.
- These tests verify the wiring of view layouts that are otherwise
  excluded from the unit-coverage denominator; they are a separate,
  required gate, not part of the 90% line-coverage number.

## Build & verify

```bash
xcodebuild -project drinkpulse.xcodeproj -scheme drinkpulse -configuration Debug \
  -destination "platform=iOS Simulator,id=$LOCAL_IOS_27_UDID" build

# Full suite — never started by an agent on its own. Always propose it to
# the owner, who decides (see "Full suite" under Quality gates).
xcodebuild test -project drinkpulse.xcodeproj -scheme drinkpulse -configuration Debug \
  -destination "platform=iOS Simulator,id=$LOCAL_IOS_27_UDID"

# Scoped — default during phase/task work (see Quality gates). Target the
# test class(es) covering the changed area only.
xcodebuild test -project drinkpulse.xcodeproj -scheme drinkpulse -configuration Debug \
  -destination "platform=iOS Simulator,id=$LOCAL_IOS_27_UDID" \
  -only-testing:drinkpulseTests/SomeAreaTests \
  -only-testing:drinkpulseUITests/SomeAreaUITests
```

Use Xcode Previews for visual verification. Always build after a
multi-file change before declaring done.

## End-of-task checklist

Run this after every **non-trivial change** before declaring the task
done. Non-trivial = new feature, new screen, architectural decision,
data model change, or multi-file refactor. Skip for typo fixes and
single-line tweaks.

1. **Build, tests & coverage** — `xcodebuild build` clean (zero warnings),
   tests green (scoped run to the changed area's test class(es)), then
   propose a full-suite run to the owner and let them decide — never start
   it yourself (see "Full suite" under Quality gates), coverage ≥90% overall and meeting
   per-layer targets. Run the coverage report command from the
   "Testing" section. If anything dropped below threshold, add
   tests in this task — do not defer. **If the change is user-facing
   (new/changed screen, control, or displayed value), confirm a
   `drinkpulseUITests` UI test exists for it and actually ran** (see
   "UI tests" under Testing) — a missing UI test blocks completion.
2. **Privacy & logging review** — per "Engineering standards": no new
   network calls or third-party SDKs; no PII/health data in logs; no
   `print` in production; errors handled or surfaced, no empty `catch`.
3. **Living docs audit** — for every living document listed in the
   "Documentation update model" section, check whether anything you
   changed contradicts what it currently says:
   - README.md — features, stack, structure still accurate?
   - .planning/PROJECT.md — scope still matches what's shipped?
   - architecture.md — patterns and module boundaries still accurate?
   - domain.md — calculations, entities, rules still accurate?
   - .planning/ROADMAP.md — completed items moved to done?
   
   Update any doc that no longer reflects reality. If unsure whether
   an update is needed, ask me — do not skip silently.
4. **File size** — no Swift file over 300 lines. Run the find command
   from "File size enforcement". Split anything that exceeds it.
5. **Plan tracking** — if working under a plan, update `execution.md`
   with what was done. If the plan is now complete, create
   `retrospective.md` and update `INDEX.md`.
6. **`docs/DEVLOG.md`** — append an entry: date + time, what changed
   and why, key decisions (including rejected alternatives), open
   questions. Never edit or delete existing entries.
7. **`.planning/ROADMAP.md`** — move completed items from "Next up" to
   the done section; update phase/plan statuses.
8. **`.claude/context/current-focus.md`** — update to reflect what
   was just finished and what comes next.
9. **`.claude/context/open-questions.md`** — remove resolved items,
   add new unresolved ones that surfaced during the task.

These files are the source of truth if the conversation history is lost.

## Git commits & push

### Commit messages
Never include Claude Code authorship, co-authorship, or any AI
attribution in commit messages (no "Co-Authored-By: Claude", no
"Generated with Claude Code", no similar lines). Commit messages
should read as if written solely by the developer.

Reference active plans where applicable: `[plan-NNNN] short summary`.

### Pushing to remote
**Never run `git push`, `git push --force`, or any remote-affecting
command without explicit, in-message permission from me for that
specific push.** "Yes, push" or "push it" in chat is the only valid
trigger. Standing permission does not exist — every push needs its
own approval.

Committing locally is fine and expected as part of the workflow.
Pushing is not.

The same rule applies to:
- `git push` (any variant)
- Creating or pushing tags to remote
- Opening pull requests via `gh pr create` or similar
- Any action that publishes changes outside my machine

## Out of scope (do not propose unprompted)

- React Native, Flutter, web frontend.
- Backend services beyond CloudKit.
- Third-party analytics or crash reporters.
- Login / account systems.
- AI-generated drink recognition from photos.
