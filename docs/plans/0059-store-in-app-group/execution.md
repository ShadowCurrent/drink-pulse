# 0059 — Execution Log

Append-only. Never edit or delete previous entries.

---

## 2027-01-01 — Start: plan frozen, rulings before the first task

### Done
- Branch `plan-0059-store-in-app-group` from `gsd/v1.5-reliability-hardening` (`17744e06`), in the main checkout, because Xcode MCP builds that one.
- Agents as in the plan: Opus, effort high, one implementer at a time, a fresh reviewer after each task.

### Rulings of the main session, from checking the tasks against each other
1. **`StoreSchemaName` gets its own file** in `Domain/Persistence/Shared/`, because the file table names none and the rule is one concept per file.
2. **The receipt in Task 3.** The launch table needs to know whether a receipt exists, but `StoreMoveReceipt` comes in Task 4. Task 3 only asks whether a file exists at `receiptURL`; an unreadable receipt therefore counts as
   existing and blocks, which is the safe side. Task 4 writes it.
3. **The protection class in Task 2.** `StoreMover` has to set the class, but `FileProtection.apply` comes in Task 6. Task 2 adds the call that sets the class of one file; Task 6 builds on it.
4. **"Check on locked iPhone" moves from Task 5 to Task 6,** because the button needs the background task and `FileProtection.apply` of Task 6. The rest of `StoreStatusSection` stays in Task 5.
5. **Background task around asynchronous work (Task 6).** The wait for the lock is asynchronous and the background task has to begin before it, so `BackgroundTaskProviding` also needs an asynchronous form of `run`.
