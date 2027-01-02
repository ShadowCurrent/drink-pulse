# 0060 — Execution log

## 2027-01-02 — Code finished

- Built as planned, on the branch of plan 0059, because it changes the same files and both wait for the same iPhone. Reviewed in the session, without a separate reviewer (owner).
- **Default off.** The owner had asked for "on" when the setting was meant for the Home Screen widgets. For the Lock Screen "off" was recommended, and the owner asked for the implementation after that. One line changes it, in `WidgetsSection` and the defaults of `WidgetSummaryRefresh` and `WidgetSummaryService`.
- All states looked at in the preview of Xcode: amount, without a limit, over the limit, outdated, Add Drink, and "Privacy Sensitive", which shows the button instead of the amount. A static preview of the Lock Screen sizes is empty; the interactive one works.
- Known limit: the amounts can change to the button for a while if WidgetKit reads the file on a locked iPhone. It tries again after 15 minutes, and every start of the app reloads.

**Checks on the iPhone (owner):**
1. Add Today to the Lock Screen in both sizes. It shows "+" and "Add Drink", and a tap opens Add Drink after the unlock.
2. Settings > Widgets > Show Amounts on Lock Screen: on. The amounts show, also on the locked iPhone.
3. iPhone Settings > Face ID & Passcode, access of Lock Screen widgets off: locked the button, unlocked the amounts.
4. Turn the setting of the app off again: no amounts, also unlocked.

## 2027-01-02 17:38 — Accepted by the owner, plan completed

Installed on the iPhone at 16:46 (`e386bfe4`). The owner: everything is fine, no more trial days. The checks were not reported one by one; see `retrospective.md`.
