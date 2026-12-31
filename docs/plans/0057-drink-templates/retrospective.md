# 0057 — Retrospective

**Completed**: 2026-12-31

## What went well
- The contract came first: templates as values, one rule for equal drinks, one place for writes. After that two agents could work at the same time, and no merge had a conflict.
- Reading a deleted SwiftData model ends the app. Reading templates only through `TemplateValues.all(_:)` solved that once, for every screen.
- The migration was tested on real store files of every older schema, also with a process killed in the middle.
- A fresh reviewer after every task found a real fault in most of them: a template's currency that stayed on other drinks, a strength of the old type that came back, a form that closed when the time zone changed.
- Random sequences over the Add Drink draft, compared with the draft before the plan, gave more certainty than examples picked by hand.

## What went wrong / surprises
- The identity of the History sections was the start of the day, which is another instant in another time zone. A change of the zone closed any form opened from a row. No earlier test could show it.
- A text of the approved plan was untrue (the footer of Drink List). It passed the plan, the task review and the audits; only the final review compared it with what Recent does.
- The accessibility audit reports texts that its own larger text pushes off the screen. Finding this out took longer than writing the audits, and needed owner decisions late in the plan.
- The first exemptions were wider than the findings, and the first AX5 audits skipped the middle of two screens. A green audit says nothing about rows that were not in view.
- The owner was first told that a control swap causes four findings in Settings. Measuring showed that it does not.
- A text field with a vertical axis loses its accessibility label once something is typed. Two older fields had this fault.

## Decisions made during execution
- Price and currency are one pick in the draft of Add Drink.
- A failed save with the switch is not rolled back, because that would drop the drink; the user is told.
- Owner decisions D57-A to D57-E and all rulings are in `execution.md`.

## Leftover open questions
- `SchemaV7` is one-way. The owner exports a backup before the first build with it goes on the iPhone.
- Recent looks at the 50 newest drinks and can be short for someone who logs mostly from templates.
- On a device: does VoiceOver list both "Template" and "Save as Template" on a History row?
- A drink without a stored time zone can still move to another day and close an open form.
- After a restore of templates only, the summary says "Added 0".
- The rows Volume and Strength of the template form are in no AX5 audit stop.
- `AddDrinkSearchedNameAuditUITests/test_longPhrase_ax5_wraps_andTheFirstTypeIsReachable` was red before this plan and still is.
- The full suite was not run (owner's choice).
