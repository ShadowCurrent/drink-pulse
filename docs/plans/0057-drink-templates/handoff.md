# 0057 — Handoff for the implementation session

**Written**: 2026-12-30. Read [design.md](design.md) first: it holds what is decided and why. This file holds only what the design does not: the state of the
work, the way of working the owner wants, and what was found in the code.

## State

- The brainstorming is done. The design is written and committed locally. No code is changed.
- The owner approved everything in the design. Do not reopen it, unless the code or Apple documentation shows that it
  cannot work or loses data. Then say so plainly and ask.
- 2026-12-30: the builder check is done and the owner approved the design as a whole. `plan.md` is written. The open gate is the owner's approval of the
  plan. After it: status in-progress, add `Frozen:`, create `execution.md`, update `INDEX.md`, then wave 1. The implementation starts in a new session.
- The owner approved these one-way steps: `SchemaV7`, and removing `isFavorite` and `colorHex`.

## Way of working (owner, 2026-12-30)

The full Superpowers workflow with separate agents. The owner asked for the agents, so starting them needs no further question.

1. **Close the design** (`superpowers:brainstorming`, from the written design on). A fresh agent does the builder check of `design.md`. Then one message to
   the owner: the proposals and what the check found, for approval. No new discovery round.
2. **Plan** (`superpowers:writing-plans`). Write `plan.md` in this folder, like plan 0056. The owner approves it; then it is frozen.
3. **Implement** (`superpowers:subagent-driven-development` with `superpowers:test-driven-development`). In waves, partly in parallel (see
   "Parallel work"), a fresh reviewer after each task. Every task starts with a failing test.
4. **Final review** by a fresh agent (`superpowers:requesting-code-review`), fixes, then `superpowers:verification-before-completion` and the end-of-task
   checklist of `AGENTS.md`.
5. **Finish** (`superpowers:finishing-a-development-branch`). Nothing is pushed without the owner's word for that push.

Keep the owner informed at each step and stop for approval after steps 1 and 2. Chat is in Polish, files are in English. Agents: Opus, effort never above high.

**Token budget (owner, 2026-12-30):** there is plenty for this plan, so quality comes before saving. The earlier rule of a lean budget does not apply here.
Agents read the source files they touch in full. The schema task and the final review each get two independent fresh reviewers: one for data
safety or correctness, one for the match with the design.

## SwiftUI first, UIKit only with approval (owner, 2026-12-30)

Everything is built in SwiftUI. UIKit is the last resort, when SwiftUI cannot do what the design asks. Before any UIKit code is written:

1. The agent that finds the limit stops that part and reports to the main session. It does not decide alone.
2. The main session asks the owner, with: what does not work and how that was shown (Apple documentation, a small test), the SwiftUI alternatives with what
   each changes for the user, the pros and cons of UIKit here, and a recommendation with the reason.
3. Work on that part waits for the owner's answer; other parts go on. The decision goes into `execution.md`, an approved UIKit part also into an ADR.

The same holds when the design is unclear about the UI or cannot be built as written: ask, do not guess.

## Parallel work (owner, 2026-12-30)

**`plan.md` settles the waves.** Where it differs from this table, the plan is right: Add Drink step 2 runs next to History in wave 3.

The owner wants several implementers at the same time where it is safe. This overrides the one-implementer rule of `superpowers:subagent-driven-development`.
Proposed waves; the plan settles them:

| Wave | Work | Agents |
|------|------|--------|
| 1 | `SchemaV7`, backup and restore; then the shared contract: types, function signatures, the new `AddDrinkRoute` case and all strings of the feature, all compiling | 1 |
| 2 | **A** Add Drink step 1: hiding, both layouts, Recent, search. **B** template form and Settings > Drink List. **C** Add Drink step 2: template as a source, draft, the switch | 2 in parallel: B next to A, then C |
| 3 | History and Edit Drink, which need the form of B | 1 or 2 |
| 4 | Merged state: all unit tests, scoped UI tests, accessibility, docs, final review | 1, then the reviewers |

- Wave 2 starts only when wave 1 is reviewed and committed.
- Each parallel agent has its own git worktree and branch from the end of wave 1, its own `-derivedDataPath` and its own iPhone 18 Pro simulator (a new
  device of that model where needed). Worktrees build with `xcodebuild`, as `AGENTS.md` says.
- The plan lists the files each agent may change; no file has two owners in one wave. A needed change outside the list goes to the main session, which decides
  and tells the others. The same holds for a change of the contract. Agents do not settle this among themselves.
- `Localizable.xcstrings`, `execution.md`, `docs/DEVLOG.md`, the living docs and the codebase map are written by the main session only. Agents report their
  strings and log entries.
- The main session merges one branch at a time, and builds and runs the unit tests of the changed area after each merge.
- Two agents at once, not three: the Mac is an M3 with 8 cores and 16 GB, and each agent runs its own build and simulator. Only one UI test run at a time on
  the whole Mac, because a loaded simulator makes UI tests fail by timeout. Agents may write code and run unit tests meanwhile.
- Remove the worktrees and the extra simulator at the end.

## Tests (owner, 2026-12-30)

- Unit tests as always: the classes of the changed area during a task, all of `drinkpulseTests` at the end.
- UI tests only for the new behaviour and the screens it changes, one UI class per run. The full suite is not run. This is the owner's choice for this plan;
  record it in `execution.md`.
- iPhone 18 Pro simulator only. Check the active run destination before each run.

## What the code looks like today

- **Types**: `DrinkTypePreset` (static), grouped by `DrinkTypeGroup+Presets.swift`. `DrinkTypeSections` is shared by Add Drink step 1, its search results and
  Edit Drink's type list, so hiding must be the choice of the caller. It writes each `Section` out, because a `ForEach` over sections crashed the List.
- **Cognac** has no row of its own; it shares "Brandy & Cognac". Hiding that row covers both.
- **Step 1**: `DrinkTypeListView`, search in `AddDrinkSearchResults` with `AddDrinkSearchOffer` (plan 0056).
- **Step 2**: `DrinkDetailInputView`, started from a `DrinkFormSource` (`.type`, `.searchedName`, `.pastDrink`). `AddDrinkDraft` keeps volume, strength and name per source;
  count, date, notes, price and currency are shared by all forms.
  A template is a new source there. Two bugs were fixed in it on 2026-12-29, so read its tests before changing it.
- **History**: `HistoryRowActions.swift` has the swipe, the context menu and the accessibility actions. `allowsFullSwipe` is already false.
- **Edit Drink**: `EditEventView.swift`, a pushed screen with `Button(role: .confirm)` in the bar and `UnsavedEditGuard`.
- **`DrinkTemplate`**: no screen creates or edits one; only the recovery screens count them. Its previews use SF Symbol names as `icon`, while the app shows emoji. Import, restore, export and the
  duplicate sweep handle it: `DataImporter`, `MergePlan`, `RestoreMerge`, `TemplateRecord`, `CurrentData`, `BackupExport`, `RecordDeduplicator`, `RecoveredRecords`,
  `RecoveredCopyReader`, `DeleteAllData`.
- `MergePlan.newTemplates` drops invalid templates without a count, "the app shows templates nowhere". That reason ends with this plan.
- `TemplateRecord` requires `colorHex` when decoding. The new decoder must accept files with and without it.
- **Migration tests**: a new schema version needs its own golden schema entry, fixtures and property coverage, as V6 has in `drinkpulseTests/Domain/Persistence/`.
- `SchemaV6` is on the owner's iPhone. It is frozen.

## Codebase map: read it before searching the code

`.planning/codebase/` was mapped on 2026-12-25 (`a0527f75`) and updated for plan 0056 on 2026-12-29. Use it instead of a new exploration of the
repository. The table is the minimum for each agent; an agent may read more of the map and of the code whenever that helps:

| Agent or task | Files |
|---------------|-------|
| builder check, planner | `ARCHITECTURE.md`, `STRUCTURE.md`, `CONCERNS.md` |
| implementer | `CONVENTIONS.md`, `TESTING.md`; for the schema task also the schema parts of `ARCHITECTURE.md` and `CONCERNS.md` |
| reviewer | `CONVENTIONS.md`, `CONCERNS.md` |

`STACK.md` and `INTEGRATIONS.md` are rarely needed here. The map only shows where to look: read the source file itself before changing it or relying on a detail.
Where they differ, the code is right; correct the map in the same task. After the plan, update the parts it made outdated.

## Apple documentation already checked (Xcode MCP, 2026-12-30)

- `swipeActions(edge:allowsFullSwipe:content:)`: several buttons per edge, in order from the edge.
- `ToolbarSpacer(.fixed)`: splits toolbar items into separate groups.
- HIG, Sheets: "Display only one sheet at a time from the main interface." HIG, Alerts: avoid alerts for common, undoable actions.

Availability was not recorded; check it with the first use.
