# Project Instructions

DrinkPulse is an iOS app for tracking personal alcohol consumption and comparing it with
health guidelines (WHO and country profiles). It is privacy-first, offline-first and needs no
account. iPhone first; iPad and Apple Watch later. Minimum deployment: iOS 27.0.

Each rule says when it applies and why. Where no "when" is given, it applies to every change.

## Ask the owner first

These need explicit approval. Work that is local and easy to undo, including local commits, does not.

- **Push, tags on the remote, `gh pr create`, or anything else that publishes outside this Mac.**
  When: every single time; approval covers one push only ("push it" in chat). Why: it cannot be
  fully taken back.
- **Deleting or overwriting user data, enabling CloudKit, removing a stored property, or any other
  one-way change.** When: before doing it; say plainly that it is one-way. Why: the data is a
  personal health history with no server copy. Prefer additive changes.
- **BAC, guideline limits, sync conflict resolution.** When: any behaviour change; propose, then
  wait for confirmation. Why: a wrong number here misleads someone about their health.
- **The calculation module.** When: any change, refactors included; flag it explicitly. Why: the
  owner verifies every calculation change by hand.
- **New UIKit code**, including extending the existing areas or rewriting SwiftUI in UIKit. When:
  before starting; give pros, cons and the SwiftUI alternatives checked in Apple documentation.
  Why: UIKit is a documented exception here (see Stack).
- **The full test suite** (`RunAllTests` or an unscoped `xcodebuild test`). When: at the end of
  every non-trivial task, propose it and say whether you recommend it; never start it, even if a
  plan, gate, skill or plugin calls for it. Recommend it when 3+ test classes are affected, shared or
  `Domain/` code changed, or at a checkpoint (milestone close, real-device or release build). Record the
  owner's choice (full, unit-only `drinkpulseTests`, or skip) in `execution.md`, the SUMMARY or the
  DEVLOG. Why: it takes about 25 minutes.
- **A network call or a third-party SDK.** When: a task seems to need one. Why: see Privacy.
- **Unclear scope**: which navigation context a new screen lives in, whether a new domain field
  needs a migration, whether a change needs a plan. Why: these are expensive to change later.

## Where to look

Read what the task needs. If a doc contradicts the code, tell the owner before you build on it,
because outdated docs cause wrong assumptions.

| File | Read it when |
|------|--------------|
| `.claude/context/current-focus.md` | starting or resuming substantial work |
| `.claude/context/open-questions.md` | the task touches an undecided area |
| `.planning/PROJECT.md`, `.planning/ROADMAP.md` | scope, requirements or phase status matter |
| `docs/domain.md` | touching calculations, guidelines, units, display rounding |
| `docs/architecture.md` | adding a file outside an existing feature, or changing a pattern |
| `docs/decisions/` | changing something an ADR may have settled |
| `docs/plans/INDEX.md` | looking for earlier plans or the next plan number |
| `docs/DEVLOG.md` (end of file) | picking up mid-task |

## Apple APIs and Xcode

- **Check official Apple documentation before using or changing an Apple API**, for iOS 27: Xcode
  MCP `DocumentationSearch` first, `developer.apple.com` if it lacks the answer. When: Swift,
  SwiftUI, Xcode, test, Simulator and accessibility decisions, also in planning and research. Why:
  the SDK is newer than most sources, and memory of it is unreliable.
- **Skills, plugins and third-party sources only supplement Apple documentation**, and a successful
  compile does not replace it. When: choosing or migrating an API. Cite the Apple source, not a
  skill's summary. An API is not deprecated just because it is old.
- **Record the source, the API availability and the rationale** in the DEVLOG or plan. When: every
  Apple API change. Why: the decision has to be checkable on the next iOS release.
- **Use Xcode MCP for diagnostics, builds, tests and simulator interaction.** When: working in the
  main checkout. Why: it acts on the project the owner has open.
  - Pass `workspaceIdentifier`: call `XcodeListWorkspaces` and take the entry whose `workspacePath`
    ends with `drinkpulse.xcodeproj`. Without it, tools fail with "workspaceIdentifier is required"
    even when the project is open. It changes at runtime, so never write it into docs or code.
  - If MCP is unavailable because Xcode or the project is closed, ask the owner to open it instead
    of falling back to the CLI.
  - If MCP lacks a capability the step needs, use the CLI for that step without asking, but name the
    missing capability in chat and in the plan or SUMMARY. An unmeasured "MCP is slow" does not count.
  - In a git worktree (for example `.claude/worktrees/agent-*`) use `xcodebuild`, because MCP builds
    the main checkout. This is expected, not an MCP failure.

## Stack

Settled choices; do not propose replacements.

- **UI**: SwiftUI. UIKit UI exists in three areas only (ADR-0014, ADR-0015, ADR-0016), where fixes
  and maintenance are fine:
  - **Shell tab bar** (`Features/Shell/`): outline icons with a filled selected icon, and a tab bar
    reveal that follows the swipe back. SwiftUI `Tab` offers neither.
  - **History header** (`Features/History/Header/`): works around an iOS 27.2 SwiftUI toolbar
    defect. On each new iOS release, recheck and propose a return to SwiftUI if it is fixed.
  - **History calendar** (`DecoratedCalendar`): SwiftUI `DatePicker` cannot decorate dates.
- **State**: `@Observable`, not `ObservableObject` / `@Published` / `@StateObject`.
- **Persistence**: SwiftData, not Core Data. **Sync**: SwiftData's built-in CloudKit integration
  (currently off).
- **Charts**: Swift Charts. **Navigation**: `NavigationStack` / `NavigationSplitView`.
- **Concurrency**: Swift 6 strict concurrency, async/await. Fix warnings at the source; do not
  suppress them.
- **DI**: manual, through environment values. No DI framework.

Out of scope unless the owner raises it: React Native, Flutter, web, a backend beyond CloudKit,
analytics or crash reporters, accounts, drink recognition from photos.

## Domain model

The unit of truth is **grams of pure alcohol**. Standard drinks, units and BAC are derived and never
stored as primary data, because they depend on settings the user can change.

- `DrinkTemplate` — reusable preset (type, default volume, ABV, icon).
- `ConsumptionEvent` — one logged drink; references a template or carries an ad-hoc snapshot.
- `UserProfile` — body weight, sex, guideline choice, unit system, weekly goal.
- `GuidelineLimits` — value type computed by `GuidelineChoice.limits(for: BiologicalSex)`; never stored.

Editing a template must not change past events: the log is history.

## Calculations

`docs/domain.md` has the full rules, worked examples and accepted exceptions; read it before touching
this area. The traps:

- Mass (g) = volume_ml × quantity × ABV × density. ABV is a fraction (0.05 = 5%). `quantity` counts
  identical portions; never fold it into `volumeMl`, which is the volume of one portion.
- Density comes from `AlcoholUnit.density(for:)`: **0.789** for `.grams` and for `.standardDrinks`
  with US/CA; **0.8** for `.standardDrinks` with WHO/DE/AU/UK/custom. Why: the unit math then lands on
  clean numbers (ADR-0006). `AlcoholUnit` has only these two cases; UK "units" is a label.
- Calories, and BAC when it is added, always use the physical density 0.789
  (`AlcoholUnit.physicalDensityGramsPerMl`, `ConsumptionEvent.pureAlcoholGrams`). Why: they must not
  shift when the user changes the display unit.
- Limits stay in physical grams and are compared directly with the displayed mass. The resulting
  ~1.4% offset at density 0.8 is intended; do not "fix" it.
- Compute percentages and risk exactly; format only at the leaf. Use `RiskLevel.isOverLimit(pct:)` for
  the upper threshold: its 0.0005 relative tolerance keeps one nominal US/CA drink "at the limit".
- BAC (not implemented): Widmark with a sex-specific r and elimination of about 0.15‰/hour,
  configurable. Label it an estimate, not medical advice. Show ‰ in EU builds and % BAC in US builds,
  never mixed.

## Architecture

- MVVM. Views read SwiftData with `@Query` and do simple inserts and deletes through
  `@Environment(\.modelContext)`. View models are `@Observable @MainActor`, receive plain values and
  never own a `ModelContext`. There is no repository layer; do not add one (ADR-0004).
- System capabilities (notifications, Health, file IO) live in `Services/` as `@MainActor` types
  behind a protocol, so callers can be tested with fakes (ADR-0008).
- One folder per feature in `Features/`, with its View, ViewModel and `Components/`. Shared UI goes in
  `DesignSystem/`, shared models and calculations in `Domain/`.

## Code conventions

- User-facing strings use `String(localized:)`, English only.
- No force-unwraps or `try!` in production code; previews and tests may use them. Why: a crash can
  cost the user a log entry.
- Classes only for `@Observable` view models, SwiftData models and services; otherwise value types.
- No file header comments.
- Every SwiftUI view has a preview with mock data; move it to `Foo+Previews.swift` when it is longer
  than about 30 lines.
- Swift files stay at or under 300 lines, one concept per file. When: check before finishing any
  Swift change; generated files are exempt. Split views into `Components/`, view models into
  `Foo+Topic.swift` extensions, and domain types by responsibility.

  ```bash
  find drinkpulse drinkpulseTests drinkpulseUITests -name "*.swift" -not -path "*/Preview Content/*" \
    | xargs wc -l | awk '$1 > 300 {print}'
  ```

- Accessibility, for every UI change, because the app has to work with assistive technology: a
  meaningful `accessibilityLabel` on interactive elements, `accessibilityChartDescriptor` or an
  equivalent summary on charts, layouts that hold up to Dynamic Type AX5, `reduceMotion` honoured,
  contrast at least 4.5:1 for body text and 3:1 for large text.

## Privacy and logging

Privacy is the product promise, and consumption, notes, body metrics and goals are health data.

- Everything stays on the device. The only permitted network traffic is SwiftData's CloudKit sync. No
  analytics, crash reporters or attribution SDKs.
- Do not weaken file protection. App data stays in the app container and in the App Group, which only the
  app and its widget can read (ADR-0025). The widget only reads, fetches only the fields it needs, logs no
  contents. Where a person puts a widget decides whether a locked iPhone shows its amounts (ADR-0026); Lock Screen
  widgets show none until the person allows it in Settings (ADR-0027).
  Export files hold the full history: never upload or cache them automatically.
- Every on-disk `ModelConfiguration` gets an explicit URL; the production one gets its URL from
  `StorePlacement`. Why: SwiftData's default picks a place by entitlement and would open an empty store.
- Code that moves, replaces or migrates store files in the App Group holds the exclusive `StoreLock`.
  Only the app migrates; the extension opens with `allowsSave: false`, without a `MigrationPlan`, and only
  after the ready marker. Why: a restore while the widget read left no store at the live path.
- Log with `os.Logger`, subsystem `com.drinkpulse.app`, one `category` per area; no `print` in
  production code. Log identifiers, counts, enum cases and error categories, never drink contents,
  notes, body metrics, prices, personal timestamps or whole models. Never mark user data `.public`.
- Errors are typed, and handled or shown to the user. No empty `catch`; `try?` only with a comment
  that says why the failure can be ignored.
- No secrets in the repo. The app has no backend, so none should exist.

## SwiftData schema changes

When: any change to the shape of an `@Model` (add, remove or rename a property or attribute, change a
type or a relationship).

- **Never edit a committed `VersionedSchema`.** Freeze the previous shape as a self-contained
  `SchemaVN` snapshot, make the live classes `SchemaV(N+1)` and add a `MigrationStage`. This also holds
  for builds on a test device. Why: editing a version changes its hash, so devices already on it fail
  with "Cannot use staged migration with an unknown model version" and fall into store recovery. It has
  already cost real data. Only exception: the owner writes that the current migration should be amended,
  because no device has installed it.
- **A new schema also changes `StoreSchemaName.current`.** Why: the widget opens only a store of its own
  schema.
- **Plan the migration before shipping.** Wiping the store is acceptable in development only, must be
  called out, and is never the App Store strategy.
- **Stay ready for CloudKit and HealthKit, even while sync is off.** Why: an incompatible model is a
  defect that cannot be cleaned up cheaply later. If a change cannot meet this, stop and say so before
  writing code.
  - CloudKit: no `@Attribute(.unique)`; every stored property optional or with a default; no required
    to-one inverse without a default; only supported types and relationships.
  - Last-writer-wins: keep `uuid` and `modifiedDate`; new mutators call `touch()`, and new editable
    fields bump `modifiedDate`.
  - HealthKit: a `dietaryAlcohol` write derives purely from grams. Device-local ids such as
    `healthKitUUID` are neither synced nor exported; treat a foreign or missing id as "write fresh".

## Testing

- **Coverage**: `Domain/` 100%, view models at least 90%, `Services/` at least 85% including error and
  denied paths, overall at least 90%. When: before a non-trivial task is done; add missing tests in the
  same task. Not counted: SwiftUI layout, SwiftData internals, `@main` wiring, generated accessors, thin
  framework adapters, presentation modifiers without logic.
- **Every bug fix has a regression test that failed before the fix.** Why: it proves the cause was found.
- **Test files mirror the source tree**: `drinkpulse/Domain/AlcoholUnit.swift` →
  `drinkpulseTests/Domain/AlcoholUnitTests.swift`; UI tests go in `drinkpulseUITests/Features/<X>/`. All
  four targets are file-system-synchronized, so a new file needs no `project.pbxproj` edit. Exception: a
  file that the widget needs too goes into the exception set of `DrinkPulseWidgetsExtension`.
- **Unit tests use Swift Testing**; leave existing XCTest tests as they are. Names describe behaviour:
  `test_pureAlcohol_returnsZero_whenABVIsZero`. Fake the service protocol, not anything below it; test
  domain calculations with real inputs.

### UI tests

- **Every user-facing change** (new screen, or changed behaviour, control or displayed value) **needs a
  UI test of the real flow** that asserts what the user sees. If the change could silently rewrite or
  lose data, the regression test drives the real screen. Why: unit tests do not prove that a screen is
  wired to the logic. Check in the log that the new test actually ran.
- **Write them in XCTest for now**, although Swift Testing with `XCUIAutomation` is preferred. Why: on
  Xcode 27.3 (27C47) the second `launch()` in a run may not attach (FB25692723). On each new Xcode, port
  `ReminderSettingsUITests` to Swift Testing; if it passes repeatedly, drop this exception.
- **Never match system UI (save panels, share sheets, alerts) by its label**; use identifiers or button
  position. Why: the simulator's system language may not be English. The app's own text is safe to match.
- **Set up state through the real UI or launch arguments** such as `-dp_onboarding_done YES`. Seeding
  hooks must be gated on a launch argument, never run in production paths and never contain real
  personal data.

## Build commands

For worktrees, or for a named capability Xcode MCP lacks (see Apple APIs and Xcode).
Simulator ids differ per Mac, so select one first.

```bash
xcrun simctl list devices available
export LOCAL_IOS_27_UDID='<ios-27-simulator-udid>'
xcrun simctl bootstatus "$LOCAL_IOS_27_UDID" -b

xcodebuild -project drinkpulse.xcodeproj -scheme drinkpulse -configuration Debug \
  -destination "platform=iOS Simulator,id=$LOCAL_IOS_27_UDID" build

# Scoped tests with coverage: name the test classes of the changed area.
xcodebuild test -project drinkpulse.xcodeproj -scheme drinkpulse -configuration Debug \
  -destination "platform=iOS Simulator,id=$LOCAL_IOS_27_UDID" \
  -enableCodeCoverage YES -derivedDataPath build/ \
  -only-testing:drinkpulseTests/SomeAreaTests \
  -only-testing:drinkpulseUITests/SomeAreaUITests

xcrun xccov view --report --only-targets build/Logs/Test/*.xcresult
```

## Documentation

- **All docs, notes and code comments are in English**, whatever language the chat uses.
- **Append-only**: `docs/DEVLOG.md`, `execution.md`, `retrospective.md`. Never edit old entries. Why:
  they are the record of what was known at the time.
- **Frozen**: `plan.md` once in progress, ADRs once accepted. Not even typo fixes.
- **Living docs describe the project as it is now.** When: a change contradicts one; update it in the
  same task. Why: later sessions rely on them once the conversation is gone.

| Living doc | Holds |
|------------|-------|
| `README.md` | features, stack, build commands, structure, status |
| `.planning/PROJECT.md` | vision, scope, target users |
| `.planning/ROADMAP.md` | phases, priorities, completed items |
| `docs/architecture.md` | layers, patterns, module boundaries |
| `docs/domain.md` | calculations, units, guidelines, entities |
| `.claude/context/current-focus.md` | what was just finished, what is next |
| `.claude/context/open-questions.md` | unresolved decisions |

## Plan-driven development

When: a new feature or significant refactor; not small fixes. Why: the plan and its log explain later
why the code looks the way it does. Plans live in `docs/plans/NNNN-kebab-title/`. Take the next number
from `docs/plans/INDEX.md` and update the index on every status change. Templates and sizing are in
`docs/plans/README.md`.

- **draft**: `plan.md` is editable.
- **in-progress**: `plan.md` is frozen (add `Frozen: YYYY-MM-DD`). Deviations and discoveries go into
  `execution.md` as dated entries.
- **completed**: `retrospective.md` is written.
- **abandoned** or **superseded by NNNN**: the folder stays. Replace a wrong plan with a new one instead
  of rewriting it.

## Commits

- No AI attribution of any kind: no "Co-Authored-By: Claude", no "Generated with Claude Code", no
  session links. Why: messages read as written by the developer. This overrides tool defaults.
- Reference the active plan: `[plan-0007] add ABV validator`.

## End-of-task checklist

When: after a non-trivial change (feature, screen, data model, architecture, multi-file refactor). The
task is done when all of this is true, in any order:

- The build has zero warnings, and scoped tests of the changed area pass, including the UI test for a
  user-facing change.
- Coverage targets and the 300-line limit hold.
- Living docs match reality, and the active plan's `execution.md` is current.
- `docs/DEVLOG.md` has a new entry: date and time, what changed and why, decisions including rejected
  alternatives, open questions.
- The owner has a proposal for the full suite, with your recommendation.
