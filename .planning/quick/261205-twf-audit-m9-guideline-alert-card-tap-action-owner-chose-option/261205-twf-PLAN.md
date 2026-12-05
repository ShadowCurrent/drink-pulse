---
phase: quick-261205-twf
plan: 01
type: execute
wave: 1
depends_on: []
files_modified:
  - .claude/context/open-questions.md
  - .planning/AUDIT-BACKLOG-2026-11-30.md
autonomous: true
requirements:
  - QUICK-261205-twf

must_haves:
  truths:
    - "The owner decision of 2026-12-05 is recorded as made: option C, tapping the Dashboard GuidelineAlertCard does nothing, the card stays informational and non-tappable. This is already the current behavior, so no Swift file, no xcstrings file and no test file changes."
    - "The section 'Guideline alert card tap action' is gone from .claude/context/open-questions.md, and no other section of that file changed (open-questions lists unresolved items only)."
    - "AUDIT-BACKLOG M9 is marked done in all three places that mention it as open: the M table row, the Group 2 bullet, and the 'Remaining after 2026-12-05' table (row removed, one closing sentence added, the same way M1/M2/M13 left that table)."
    - "No M9 line in the backlog still says 'blocked' or asks the owner to pick an option."
    - "docs/DEVLOG.md, .claude/context/current-focus.md, .planning/STATE.md, .planning/ROADMAP.md and every Swift or xcstrings file are untouched: the coordinator owns the shared files, and 261205-twe owns the code files."
    - "One local commit holding exactly the two doc files, message starting [quick-261205-twf], no AI attribution lines. Nothing pushed."
  artifacts:
    - path: ".claude/context/open-questions.md"
      provides: "Guideline alert card tap action section removed"
    - path: ".planning/AUDIT-BACKLOG-2026-11-30.md"
      provides: "M9 marked done with the owner decision text, Remaining table row removed"
  key_links:
    - from: ".planning/AUDIT-BACKLOG-2026-11-30.md (M9 row)"
      to: "drinkpulse/Features/Dashboard/Components/GuidelineAlertCard.swift"
      via: "Done text states the card stays non-tappable (GroupBox + Label, no Button, no tap handler)"
---

<objective>
Close audit item M9 as a docs-only change. Owner decision 2026-12-05 (direct question in session): tapping the Dashboard `GuidelineAlertCard` does nothing (option C). The card stays informational and non-tappable, which is what the code already does, so there is no code change.

Purpose: living docs must match reality (AGENTS.md "Documentation update model"). open-questions.md lists unresolved items only and removes resolved ones; the audit backlog records what is done and what remains.
Output: one section removed from open-questions.md, three M9 mentions closed in the audit backlog, one local commit of those two files.

Not applicable, one line each:
- Tracer-first and TDD: docs only, no layer to wire and no behavior to test (type execute).
- ai-integration API coverage: no AI or LLM integration.
- assumption-delta: nothing assumed about code or API behavior beyond the precondition check in Task 1.
- schema-gate: no SwiftData model, VersionedSchema, CloudKit or HealthKit surface is touched.
- Apple documentation (AGENTS.md rule 5): no Apple API is added or changed, so there is no availability entry to record. Option C keeps the existing SwiftUI `GroupBox` unchanged.
- Living-docs audit: README.md and docs/architecture.md mention `GuidelineAlertCard` only as a component name in file lists. Neither says it is tappable, so neither needs an edit. docs/domain.md does not describe a tap action.

Source audit (all four artifact types):
- GOAL (batch item description): record option C, close M9 docs-only. COVERED by Task 1 (open-questions) and Task 2 (backlog).
- REQ: no ROADMAP phase requirement IDs for a quick item; the plan carries QUICK-261205-twf. COVERED.
- RESEARCH: none for this item. No RESEARCH.md exists. Nothing to cover.
- CONTEXT: coordinator context, three work points. (1) open-questions removal: Task 1. (2) backlog M9 marked done at ~52, ~97 and the Remaining table ~127, same style as M1/M13/M2: Task 2. (3) DEVLOG, current-focus, STATE are not touched by this item: honored (see Task 3 verify and the "Handoff to the coordinator" list in the success criteria). No deferred ideas apply.
</objective>

<execution_context>
@~/.claude/gsd-core/workflows/execute-plan.md
@~/.claude/gsd-core/templates/summary.md
</execution_context>

<context>
@./CLAUDE.md
@./AGENTS.md
@.planning/STATE.md
@.claude/context/open-questions.md
@.planning/AUDIT-BACKLOG-2026-11-30.md
@drinkpulse/Features/Dashboard/Components/GuidelineAlertCard.swift

Conventions found in the files (read before editing):
- open-questions.md line 3: "Move items here when they arise; remove them when resolved (note the resolution)." Precedent: the 2026-12-04 resolution of items d and f was removed from its section and noted in one line inside the section that survived. This M9 section has no surviving content, so the whole section goes. The resolution note lives in the audit backlog Done row (Task 2) and in the coordinator's DEVLOG entry.
- Backlog Done style (M1, M2, M13, S11): `**Done 2026-12-05 (quick 261205-xxx).** <what was decided or done>. Was: <original item text>`. The "Remaining after 2026-12-05" table lists only open items; finished items leave it and are named in the sentence above it.
- Current code state, checked while planning: `GuidelineAlertCard` is a `GroupBox` with a `Label`, combined accessibility element, identifier `today.alert`. It has no `Button`, no `NavigationLink` and no tap handler. Its one call site, `DashboardView.swift:39`, does not wrap it in a tap handler.
</context>

<tasks>

<task type="auto">
  <name>Task 1: Remove the resolved alert-card tap section from open-questions.md</name>
  <files>.claude/context/open-questions.md</files>
  <precondition>The card is non-tappable today: `grep -cE 'Button|NavigationLink|onTapGesture' drinkpulse/Features/Dashboard/Components/GuidelineAlertCard.swift` prints 0, and the call site in `drinkpulse/Features/Dashboard/DashboardView.swift` (around line 39) has no tap wrapper. If either check fails, stop and report: option C would then need a code change, which this item excludes.</precondition>
  <action>
Per the owner decision of 2026-12-05 (option C, no tap action; the card stays non-tappable):

1. Read the file. Find the section about the red Dashboard alert card and what a tap on it does (its heading ends in "tap action"). It sits between the "Multi-currency spend aggregation" section and the "DST-at-midnight days in `Calendar.days(in:)`" section, and lists options A, B and C.
2. Delete that whole section with one `Edit`: the heading line, its Question, Options (A, B, C), Current state and To resolve paragraphs, the closing `---` rule that follows it, and the one blank line after that rule. After the edit, the `---` rule that ends the Multi-currency section is followed by one blank line and then the `## DST-at-midnight days` heading, so exactly one `---` separates those two sections.
3. Do not leave a stub, a "Resolved" line or a tombstone. The file lists unresolved items only (its line 3), and the resolution is recorded in the backlog row (Task 2) and by the coordinator in DEVLOG.
4. Change nothing else in the file. In particular leave every other section, the intro line and all trailing text as they are.

Edit with the Edit tool (scoped replacement), never Write. English only.
  </action>
  <verify>
    <automated>cd /Users/fempter/Developer/drinkpulse && F=.claude/context/open-questions.md && NS=$(git diff --numstat -- $F) && [ "$NS" = "$(printf '0\t15\t%s' "$F")" ] && [ "$(grep -c 'Guideline alert card tap action' $F)" = 0 ] && [ "$(grep -c 'GuidelineAlertCard' $F)" = 0 ] && [ "$(grep -c '^## Multi-currency spend aggregation' $F)" = 1 ] && [ "$(grep -c '^## DST-at-midnight days' $F)" = 1 ] && [ "$(awk 'prev=="---" && $0=="---" {c++} {if ($0!="") prev=$0} END{print c+0}' $F)" = 0 ] && echo OK</automated>
    Baselines recorded against the current tree: section-name count [HEAD=1 EXPECT=0]; `GuidelineAlertCard` count [HEAD=1 EXPECT=0]; the diff must be 15 pure deletions, 0 insertions [HEAD=no diff, EXPECT=0 insertions 15 deletions]; the two neighbor headings [HEAD=1 EXPECT=1, invariant]; consecutive `---` rules ignoring blank lines [HEAD=0 EXPECT=0, invariant that guards the removal seam].
  </verify>
  <done>The section is gone, nothing else in open-questions.md changed (15 deleted lines, 0 added), the Multi-currency and DST sections are still separated by exactly one `---` rule.</done>
</task>

<task type="auto">
  <name>Task 2: Mark M9 done in AUDIT-BACKLOG-2026-11-30.md</name>
  <files>.planning/AUDIT-BACKLOG-2026-11-30.md</files>
  <action>
Per the owner decision of 2026-12-05 (option C), close M9 with five scoped `Edit` calls, in the same style as the M1, M2 and M13 rows. Read the file first and copy each old string exactly. Edit only the M9 parts of each line: other items on the same lines (M7 and M10) stay exactly as written.

1. M table, the row whose ID cell is `M9` (about line 52). Replace the row with: ID `M9`, priority `[L]`, item text `**Done 2026-12-05 (quick 261205-twf).** Owner decision, option C: tapping the Dashboard guideline alert card does nothing; the card stays informational and non-tappable, as it already was. No code change, docs-only closure. Was: ` followed by the original item title copied from the old row. Keep the three-column pipe format. The "Was:" text must not repeat the old trailing remark about the owner picking an option.
2. Execution grouping, Group 2 bullet for `M9` (about line 97). Keep the leading `- **M9**:` and the existing item title that follows it. Replace only the closing remark about the owner choice with `**Done 2026-12-05 (quick 261205-twf).** Owner chose option C (no action), docs-only closure.` Keep the bullet a single line.
3. The sentence under Group 2 that begins "Run M1 + M10 first" (about line 99). Change only the M7/M9 clause: it now reads "add M7 to the same or a second batch once decided (M9 is closed)". Leave the rest of the sentence and the following wrapped line untouched.
4. "Remaining after 2026-12-05" intro sentence (about line 122, begins "Done and pushed"). Keep it as is and append one sentence on the same line: `M9 closed 2026-12-05 (quick 261205-twf): owner chose option C, no action.` Do not claim it was pushed: this commit is local.
5. "Remaining after 2026-12-05" table (about line 127). Delete the whole row for M9 (order 1, "quick batch (group 2), with M7"). The M7 row above it and every other row stay unchanged.

Do not edit any other row, heading or table. English only. Edit tool only, never Write.
  </action>
  <verify>
    <automated>cd /Users/fempter/Developer/drinkpulse && F=.planning/AUDIT-BACKLOG-2026-11-30.md && NS=$(git diff --numstat -- $F) && [ "$NS" = "$(printf '4\t5\t%s' "$F")" ] && [ "$(grep -n 'M9' $F | grep -ciE 'blocked|picks|pick an|picking')" = 0 ] && [ "$(grep -c '^| 1 | M9' $F)" = 0 ] && [ "$(grep -c 'quick 261205-twf' $F)" -ge 3 ] && [ "$(grep -c '^| M9 | \[L\] | \*\*Done 2026-12-05' $F)" = 1 ] && [ "$(grep -c '^| 1 | M7 Insights trend semantics' $F)" = 1 ] && echo OK</automated>
    Baselines recorded against the current tree: M9 lines that still say blocked, picks, pick an or picking [HEAD=3 EXPECT=0]; Remaining-table M9 row [HEAD=1 EXPECT=0]; `quick 261205-twf` mentions [HEAD=0 EXPECT>=3]; Done-style M9 row [HEAD=0 EXPECT=1]; M7 Remaining row [HEAD=1 EXPECT=1, invariant]; diff shape 4 insertions and 5 deletions (rows at about lines 52, 97, 99, 122 replaced, row at about line 127 deleted) [HEAD=no diff].
  </verify>
  <done>M9 reads as done everywhere it was open, the Remaining table no longer lists it, no M9 line says blocked, and no other backlog line changed.</done>
</task>

<task type="auto">
  <name>Task 3: Review the diff and commit the two doc files</name>
  <files>.claude/context/open-questions.md, .planning/AUDIT-BACKLOG-2026-11-30.md</files>
  <action>
1. Run `git diff -- .claude/context/open-questions.md .planning/AUDIT-BACKLOG-2026-11-30.md` and read it once. Confirm the diff holds only what Tasks 1 and 2 describe. If anything else changed, revert that hunk before committing.
2. Confirm the shared files are not modified: `git status --short` must not list `docs/DEVLOG.md`, `.claude/context/current-focus.md`, `.planning/STATE.md`, `.planning/ROADMAP.md`, any `.swift` file or `Localizable.xcstrings`. Other items of this batch may have modified some of them in their own worktrees; this item must not stage them.
3. Stage exactly the two files by explicit path (never `git add -A` or `git add .`; the untracked `.planning/quick-batches/` directory and this item's own PLAN and SUMMARY files are handled by the batch coordinator and stay out of this commit).
4. Commit locally with the message `[quick-261205-twf] docs: audit M9 closed, guideline alert card stays non-tappable (owner option C)`. The message has no Co-Authored-By line, no "Generated with" line and no other AI attribution (AGENTS.md "Commit messages"). Pass it with plain `-m`, one flag, no trailer.
5. Do not run `git push` or any remote-affecting command. No build and no test run: nothing in this item can change app behavior.
  </action>
  <verify>
    <automated>cd /Users/fempter/Developer/drinkpulse && FILES=$(git show --name-only --format= HEAD) && SUBJ=$(git log -1 --format=%s) && BODY=$(git log -1 --format=%B) && [ "$FILES" = "$(printf '.claude/context/open-questions.md\n.planning/AUDIT-BACKLOG-2026-11-30.md')" ] && [ "${SUBJ#\[quick-261205-twf\] }" != "$SUBJ" ] && [ "$(printf '%s' "$BODY" | grep -ciE 'co-authored|generated with|claude')" = 0 ] && [ -z "$(git status --short -- .claude/context/open-questions.md .planning/AUDIT-BACKLOG-2026-11-30.md)" ] && echo OK</automated>
    Baselines: files in the new commit [EXPECT exactly 2, listed by `git show --name-only --format= HEAD`]; attribution lines in the message [EXPECT=0]; the two files clean after the commit.
  </verify>
  <done>One local commit with exactly the two doc files and a `[quick-261205-twf]` message without attribution. Nothing pushed.</done>
</task>

</tasks>

<threat_model>
## Trust Boundaries

| Boundary | Description |
|----------|-------------|
| none | Documentation-only change to two markdown files. No code, no input handling, no network, no stored user data, no dependency change. |

## STRIDE Threat Register

ASVS level 1, block on high. Threat IDs are unique within the phase; no earlier PLAN in this quick directory exists, so numbering starts at 01.

| Threat ID | Category | Component | Severity | Disposition | Mitigation Plan |
|-----------|----------|-----------|----------|-------------|-----------------|
| T-quick-261205-twf-01 | Tampering | `.claude/context/open-questions.md`, audit backlog (project docs) | low | mitigate | Scoped `Edit` only, never `Write`; Task 1 and 2 verify the exact diff shape (15 deletions; 4 insertions and 5 deletions); Task 3 stages the two files by explicit path so no unrelated change is committed. |
| T-quick-261205-twf-02 | Information Disclosure | commit message and doc text | low | mitigate | Text states a product decision only: no personal data, no health data, no secrets. Commit message carries no AI attribution (AGENTS.md). Nothing is pushed or published. |
| T-quick-261205-twf-03 | Repudiation | owner decision record | low | accept | The decision is recorded in the backlog Done row with its date and quick id; the coordinator adds the DEVLOG entry. No separate audit trail needed at this level. |
| T-quick-261205-twf-04 | Elevation of Privilege | n/a | low | accept | No privileged operation, no remote action, no permission change. |
| T-quick-261205-twf-SC | Tampering | npm/pip/cargo installs | high | mitigate | No package-manager install in this plan, so the package-legitimacy gate has nothing to check and no checkpoint is needed. Kept as the reserved row. |
</threat_model>

<verification>
Run after Task 3, from the repo root:
- `git show --stat --format=%s HEAD` lists exactly `.claude/context/open-questions.md` and `.planning/AUDIT-BACKLOG-2026-11-30.md`.
- `grep -c 'Guideline alert card tap action' .claude/context/open-questions.md` prints 0.
- `grep -n 'M9' .planning/AUDIT-BACKLOG-2026-11-30.md` shows only Done wording and the "M9 is closed" clause.
- `git show --name-only --format= HEAD` lists no DEVLOG, current-focus, STATE, ROADMAP, `.swift` or `xcstrings` path.
- `git log origin/main..HEAD --oneline` lists this commit as unpushed (local read only, no fetch).
</verification>

<success_criteria>
- open-questions.md has no "Guideline alert card tap action" section and is otherwise byte-identical.
- The audit backlog shows M9 as done (option C, quick 261205-twf) in the M table and the Group 2 bullet, notes it in the Remaining sentence, and no longer lists it in the Remaining table.
- One local commit, two files, `[quick-261205-twf]` message, no AI attribution, nothing pushed.
- No Swift, xcstrings, DEVLOG, current-focus, STATE or ROADMAP file touched.

Handoff to the coordinator (shared files this item deliberately did not edit):
- `docs/DEVLOG.md`: append one entry recording the owner decision (2026-12-05, option C, card stays non-tappable, M9 docs-only closure, no code change, no test run).
- `.claude/context/current-focus.md`: the line that reads "Group 2 rest: M7 and M9 as a quick batch, blocked on owner decisions" should drop M9 at batch completion.
</success_criteria>

<output>
Create `.planning/quick/261205-twf-audit-m9-guideline-alert-card-tap-action-owner-chose-option/261205-twf-SUMMARY.md` when done
</output>
